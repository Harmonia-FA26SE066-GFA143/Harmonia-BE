using System.Buffers;
using System.Diagnostics;
using System.Globalization;
using System.Numerics;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.Json;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Domain.Common;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using NAudio.Wave;
using NAudio.Wave.SampleProviders;

namespace Harmonia.Infrastructure.ExternalServices;

/// <summary>
/// Signal-analysis scoring of a recording against the notes.json of a MIDI material. A sung recording:
/// 1. decode to mono 16 kHz (WAV in managed code, MP3/M4A through Windows Media Foundation);
/// 2. track the sung pitch with YIN, one frame every 100 ms;
/// 3. align the sung frames to each reference track with subsequence DTW, ignoring the octave so a man singing
///    a soprano line is not penalised, and keep the member's own voice part (a track named like one of their vocal
///    skills), or the track that matches best when no track name says which part is theirs;
/// 4. pitch = share of frames within half a semitone; rhythm = how steady the singing is within each 5-second stretch
///    and how little the tempo changes between stretches. The overall tempo is the singer's choice, not scored;
/// 5. list the worst 5-second stretches (flat, sharp, rushing, dragging) for the AI comment and the client, and
///    whether another voice part fits clearly better than the member's own (wrong part).
/// An instrument recording is scored on chords instead (PracticeAudioScorer.Chords.cs).
/// </summary>
public partial class PracticeAudioScorer(HttpClient httpClient, ILogger<PracticeAudioScorer> logger,
    [FromKeyedServices(nameof(PracticeAudioScorer))] IMemoryCache notesCache) : IPracticeAudioScorer
{
    public const int SampleRate = 16000;

    private const double FrameSeconds = 0.1;
    private const int Hop = (int)(SampleRate * FrameSeconds);
    // YIN integration window: two periods of the lowest note.
    private const int Window = 480;
    private const int MinLag = SampleRate / 1100;
    private const int MaxLag = SampleRate / 65;
    private const double YinThreshold = 0.15;

    private const double MaxSeconds = 10 * 60;
    // Two seconds of singing at least; below that there is nothing to judge.
    private const int MinVoicedFrames = 20;
    // Caps the DTW direction matrix at 5 min of voice x 10 min of reference (18 MB).
    private const int MaxSungFrames = 3000;

    // Issues are looked for in stretches of this much reference time.
    private const double IssueSeconds = 5;
    private const int MaxIssues = 5;
    // Smaller drifts are within what a choir member can hear and fix alone.
    private const double IssueSemitones = 0.4;
    private const double IssueTempoPercent = 20;
    // Another part fits clearly better than the member's own: this many points higher, and sung mostly in tune.
    private const int WrongPartPoints = 15;
    private const int WrongPartMinPitch = 60;
    private const int VoiceShiftSampleStep = 4;
    private const double VoiceShiftMinimumCoverage = 0.55;
    private const double VoiceShiftMinimumPitchGain = 0.2;
    private const double VoiceShiftSemitoneTolerance = 0.3;
    private const double VoiceShiftMinimumAgreement = 0.65;

    // Vietnamese voice-part names (without diacritics, as PartKey leaves them) and the skill each one is.
    private static readonly (string Vietnamese, string Part)[] PartAliases =
        [("nu cao", "soprano"), ("nu tram", "alto"), ("nam cao", "tenor"), ("nam tram", "bass")];
    // Words that only number or label a part: "Alto 1", "Tenor II", "Bè nữ cao".
    private static readonly HashSet<string> PartNoise = ["be", "i", "ii", "iii", "iv"];

    public Task<Result<PracticeAudioScoreResponse>> ScoreAsync(
        Stream audio, string fileName, string notesUrl, bool asInstrument, IReadOnlyCollection<string> expectedParts,
        CancellationToken cancellationToken, PracticeScoreReferenceOptions? reference = null)
        => ScoreRecordingAsync(audio, null, fileName, notesUrl, asInstrument, expectedParts, cancellationToken, reference);

    public Task<Result<PracticeAudioScoreResponse>> ScoreAsync(
        string audioUrl, string fileName, string notesUrl, bool asInstrument, IReadOnlyCollection<string> expectedParts,
        CancellationToken cancellationToken, PracticeScoreReferenceOptions? reference = null)
        => ScoreRecordingAsync(null, audioUrl, fileName, notesUrl, asInstrument, expectedParts, cancellationToken, reference);

    private async Task<Result<PracticeAudioScoreResponse>> ScoreRecordingAsync(
        Stream? audio, string? audioUrl, string fileName, string notesUrl, bool asInstrument,
        IReadOnlyCollection<string> expectedParts, CancellationToken cancellationToken, PracticeScoreReferenceOptions? reference)
    {
        var timer = Stopwatch.StartNew();
        byte[]? notes = null;
        var hit = reference?.NotesKey is { } key && notesCache.TryGetValue(key, out notes);
        var notesTask = hit ? Task.FromResult(notes) : DownloadAsync(notesUrl, cancellationToken);
        var audioTask = audioUrl is null ? Task.FromResult<byte[]?>(null) : DownloadAsync(audioUrl, cancellationToken);
        await Task.WhenAll(notesTask, audioTask);
        cancellationToken.ThrowIfCancellationRequested();
        notes = await notesTask;
        using var downloaded = await audioTask is { } bytes ? new MemoryStream(bytes) : null;
        audio ??= downloaded;
        logger.LogInformation("Practice scoring downloads took {ElapsedMs} ms, notes cache hit: {CacheHit}",
            timer.ElapsedMilliseconds, hit);
        if (audio is null || notes is null)
            return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.ExternalStorageFailed);

        var result = ScoreCore(audio, fileName, notes, asInstrument, expectedParts, reference, logger, notesCache);
        if (!hit && result.IsSuccess && reference?.NotesKey is { } cacheKey)
            notesCache.Set(cacheKey, notes, new MemoryCacheEntryOptions
            {
                Size = notes.Length, AbsoluteExpirationRelativeToNow = TimeSpan.FromMinutes(10)
            });
        return result;
    }

    /// <summary>One reference note of notes.json, times in seconds.</summary>
    private readonly record struct Note(int Track, int Pitch, double Start, double End);

    // Cache reference frames only. Mapping a track to a singer always uses the current request.
    // A null track represents the instrumental mix across all tracks.
    private readonly record struct FrameCache(IMemoryCache? Cache, PracticeScoreReferenceOptions? Reference)
    {
        public List<T> Get<T>(int? track, Func<List<T>> build)
        {
            if (Cache is null || Reference?.NotesKey is not { } source) return build();
            var key = (source, Reference.FromMeasure, Reference.ToMeasure, track);
            if (Cache.TryGetValue(key, out List<T>? frames) && frames is not null) return frames;
            frames = build();
            // Each frame holds an index and a double or a reference to a 12-double chroma array.
            var size = 256L + frames.Capacity * 16L + (track is null ? frames.Count * 120L : 0);
            if (frames.Count > 0)
                Cache.Set(key, frames, new MemoryCacheEntryOptions
                {
                    Size = size, AbsoluteExpirationRelativeToNow = TimeSpan.FromMinutes(10)
                });
            return frames;
        }
    }

    /// <summary>
    /// Where the matched frames sit in time (frame indexes, 100 ms each) and which reference frames start something
    /// new: a note for a sung line, a chord for an instrument. Timing is judged only at those onsets.
    /// </summary>
    private sealed record Timeline(int[] SungFrames, int[] RefFrames, bool[] RefOnsets);

    /// <summary>
    /// The whole analysis, without network access. <paramref name="asInstrument"/> scores chords against every track
    /// together instead of a sung line against a track. <paramref name="expectedParts"/>: the member's voice parts.
    /// </summary>
    public static Result<PracticeAudioScoreResponse> Score(
        Stream audio, string fileName, byte[] notesJson, bool asInstrument = false,
        IReadOnlyCollection<string>? expectedParts = null, PracticeScoreReferenceOptions? reference = null,
        ILogger? timingLogger = null)
        => ScoreCore(audio, fileName, notesJson, asInstrument, expectedParts, reference, timingLogger, null);

    private static Result<PracticeAudioScoreResponse> ScoreCore(
        Stream audio, string fileName, byte[] notesJson, bool asInstrument, IReadOnlyCollection<string>? expectedParts,
        PracticeScoreReferenceOptions? reference, ILogger? timingLogger, IMemoryCache? cache)
    {
        var timer = Stopwatch.StartNew();
        var samples = Decode(audio, fileName);
        var decodeMs = timer.ElapsedMilliseconds;
        if (samples is null) return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.PracticeAudioUnreadable);

        List<(int Id, string Name, string? PartId)> tracks;
        List<Note> notes;
        var measures = new Dictionary<string, ScoreTimelineMetadata>();
        var startOffset = 0.0;
        try
        {
            using var document = JsonDocument.Parse(notesJson);
            var root = document.RootElement;
            (tracks, notes) = ReadNotes(root);
            if (!asInstrument && reference != null && root.TryGetProperty("measures", out _))
                foreach (var part in tracks.Select(t => t.PartId).OfType<string>().Distinct())
                    measures[part] = ScoreTimelineReader.Read(root, part);
            if (reference is { FromMeasure: { } from, ToMeasure: { } to })
            {
                if (!ScoreTimelineReader.Read(root).TryGetWindow(from, to, out var window))
                    return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.PracticePassageInvalid);

                startOffset = window.Start;
                notes = notes.Where(n => n.Start < window.End && window.Start < n.End)
                    .Select(n => n with
                    {
                        Start = Math.Max(n.Start, window.Start) - window.Start,
                        End = Math.Min(n.End, window.End) - window.Start,
                    }).ToList();
            }
        }
        catch (Exception ex) when (ex is JsonException or KeyNotFoundException or InvalidOperationException or FormatException)
        {
            return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.PracticeReferenceMissing);
        }

        var preparedMs = timer.ElapsedMilliseconds;
        var mono = CollectionsMarshal.AsSpan(samples);
        var frames = new FrameCache(cache, reference);
        var result = asInstrument ? ScoreChords(mono, notes, frames)
            : ScoreVoice(mono, tracks, notes, expectedParts ?? [], reference, measures, startOffset, frames);
        timingLogger?.LogInformation(
            "Practice scoring: decode {DecodeMs} ms, reference {ReferenceMs} ms, analysis {AnalysisMs} ms, instrument: {Instrument}",
            decodeMs, preparedMs - decodeMs, timer.ElapsedMilliseconds - preparedMs, asInstrument);
        return result;
    }

    /// <summary>
    /// Scores the sung line against every track, then keeps the member's own part (the best of the tracks named like
    /// one of <paramref name="expectedParts"/>). With no such track, the best track overall.
    /// </summary>
    private static Result<PracticeAudioScoreResponse> ScoreVoice(
        ReadOnlySpan<float> samples, List<(int Id, string Name, string? PartId)> tracks, List<Note> notes,
        IReadOnlyCollection<string> expectedParts, PracticeScoreReferenceOptions? reference,
        Dictionary<string, ScoreTimelineMetadata> measures, double startOffset, FrameCache frames)
    {
        var sung = Voiced(TrackPitch(samples)).Take(MaxSungFrames).ToList();
        if (sung.Count < MinVoicedFrames) return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.PracticeAudioUnreadable);

        var compared = tracks
            .Select(t => (t.Name, t.PartId, Frames: frames.Get(t.Id,
                () => ReferencePitches(notes.Where(n => n.Track == t.Id).ToList()))))
            .Where(t => t.Frames.Count > 0)
            .Select(t =>
            {
                var hasMapping = reference is not null && t.PartId is not null
                    && reference.TrackVoiceParts.ContainsKey(t.PartId);
                var isOwn = hasMapping && reference is not null
                    ? reference.ExpectedSkillIds.Contains(reference.TrackVoiceParts[t.PartId!])
                    : expectedParts.Any(part => IsPart(t.Name, part));
                var isKnown = hasMapping || isOwn || PartAliases.Any(part => IsPart(t.Name, part.Part));
                MeasureMap? map = null;
                if (reference != null && t.PartId != null && measures.TryGetValue(t.PartId, out var metadata))
                {
                    var ids = hasMapping ? new[] { reference.TrackVoiceParts[t.PartId] }
                        : reference.VoiceNames.Where(x => IsPart(t.Name, x.Value)).Select(x => x.Key).ToArray();
                    if (ids.Length == 1)
                        map = new MeasureMap(ids[0], metadata, startOffset);
                }
                return (IsOwn: isOwn, t.Frames, Map: map,
                    Result: Compare(sung, t.Frames, t.Name, map) with { IsTrackVoicePartUnknown = !isKnown });
            })
            .ToList();
        if (compared.Count == 0) return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.PracticeReferenceMissing);

        var best = compared.MaxBy(x => x.Result.Score).Result;
        var ownTrack = compared.Where(x => x.IsOwn).OrderByDescending(x => x.Result.Score).FirstOrDefault();
        if (ownTrack.Result is not { } own) return Result<PracticeAudioScoreResponse>.Success(best);

        if (ReportsKeyShift(own))
        {
            // A strong match to another known part in the written key takes precedence over a transposed fit.
            var inKeyAlternative = compared.Where(x => !x.IsOwn && !x.Result.IsTrackVoicePartUnknown
                && x.Result is { Score: >= 80, PitchScore: >= 85 } && !ReportsKeyShift(x.Result))
                .Select(x => x.Result).MaxBy(x => x.Score);
            if (inKeyAlternative is not null)
            {
                var ownInKey = Compare(sung, ownTrack.Frames, own.TrackName!, ownTrack.Map, allowShift: false);
                if (inKeyAlternative.Score - ownInKey.Score >= WrongPartPoints)
                {
                    best = inKeyAlternative;
                    own = ownInKey;
                }
            }
        }

        var lead = best.Score - own.Score;
        if (lead < WrongPartPoints || best.PitchScore < WrongPartMinPitch || best.IsTrackVoicePartUnknown)
            return Result<PracticeAudioScoreResponse>.Success(own);

        var wrongPart = new PracticeScoreIssue(
            Math.Round(sung[0].Frame * FrameSeconds, 1), Math.Round(sung[^1].Frame * FrameSeconds, 1),
            PracticeScoreIssue.WrongPart, lead);
        return Result<PracticeAudioScoreResponse>.Success(own with
        {
            MatchedTrackName = best.TrackName,
            Analysis = own.Analysis is { } analysis ? analysis with
            {
                Issues = [.. analysis.Issues, new PracticeMeasureIssue(wrongPart.Kind, lead, null, null)],
            } : null,
            Issues = [wrongPart, .. own.Issues.Take(MaxIssues - 1)],
        });
    }

    private static bool ReportsKeyShift(PracticeAudioScoreResponse score) =>
        score.Issues.Any(x => x.Kind == PracticeScoreIssue.KeyShift);

    /// <summary>
    /// True when a track name names the voice part: "S", "Sop." or "Soprano 1" for Soprano, "Bè nữ cao" for Soprano.
    /// Case, diacritics, punctuation and part numbers are ignored.
    /// </summary>
    private static bool IsPart(string trackName, string part)
    {
        var (track, skill) = (PartKey(trackName), PartKey(part));
        if (track.Length == 0 || skill.Length == 0) return false;

        return skill.StartsWith(track, StringComparison.Ordinal) || track.Split(' ').Contains(skill);
    }

    /// <summary>Lower case, no diacritics, letters only, without numbering words, Vietnamese part names translated.</summary>
    private static string PartKey(string name)
    {
        var letters = new StringBuilder();
        foreach (var c in name.ToLowerInvariant().Replace('đ', 'd').Normalize(NormalizationForm.FormD))
        {
            if (CharUnicodeInfo.GetUnicodeCategory(c) == UnicodeCategory.NonSpacingMark) continue;
            letters.Append(char.IsAsciiLetterLower(c) ? c : ' ');
        }

        var key = " " + string.Join(' ', letters.ToString()
            .Split(' ', StringSplitOptions.RemoveEmptyEntries)
            .Where(word => !PartNoise.Contains(word))) + " ";
        foreach (var (vietnamese, partName) in PartAliases)
            key = key.Replace($" {vietnamese} ", $" {partName} ", StringComparison.Ordinal);
        return key.Trim();
    }

    private async Task<byte[]?> DownloadAsync(string url, CancellationToken cancellationToken)
    {
        try
        {
            return await httpClient.GetByteArrayAsync(url, cancellationToken);
        }
        catch (Exception ex) when (
            ex is HttpRequestException || (ex is TaskCanceledException && !cancellationToken.IsCancellationRequested))
        {
            // The signed URL is not logged.
            logger.LogWarning(ex, "Practice audio scoring could not download a file");
            return null;
        }
    }

    /// <summary>Mono samples at <see cref="SampleRate"/>, at most <see cref="MaxSeconds"/>; null when undecodable.</summary>
    private static List<float>? Decode(Stream audio, string fileName)
    {
        var isWav = Path.GetExtension(fileName).Equals(".wav", StringComparison.OrdinalIgnoreCase);
        // shortcut: MP3/M4A decode through Windows Media Foundation (App Service is Windows); move to FFmpeg if hosting leaves Windows.
        if (!isWav && !OperatingSystem.IsWindows()) return null;

        try
        {
            using WaveStream reader = isWav ? new WaveFileReader(audio) : new StreamMediaFoundationReader(audio);
            var channels = reader.WaveFormat.Channels;
            var provider = new WdlResamplingSampleProvider(reader.ToSampleProvider(), SampleRate);

            // WAV duration is known. Reserve one extra block for resampling at the end.
            var capacity = isWav ? (int)(Math.Min(MaxSeconds, reader.TotalTime.TotalSeconds + 1) * SampleRate) : 0;
            var mono = new List<float>(capacity);
            var buffer = new float[SampleRate * channels];
            int read;
            while (mono.Count < MaxSeconds * SampleRate && (read = provider.Read(buffer)) > 0)
            {
                for (var i = 0; i + channels <= read; i += channels)
                {
                    var sum = 0f;
                    for (var c = 0; c < channels; c++) sum += buffer[i + c];
                    mono.Add(sum / channels);
                }
            }

            return mono;
        }
        catch (Exception ex) when (
            ex is FormatException or COMException or InvalidDataException or EndOfStreamException
                or ArgumentException or InvalidOperationException or NotSupportedException)
        {
            return null;
        }
    }

    /// <summary>YIN pitch per frame in MIDI semitones (69 = A4), NaN where nobody sings.</summary>
    private static double[] TrackPitch(ReadOnlySpan<float> x)
    {
        // Each frame reads Window + MaxLag + 1 samples.
        if (x.Length < Window + MaxLag + 1) return [];
        var frameCount = (x.Length - Window - MaxLag - 1) / Hop + 1;

        var rms = new double[frameCount];
        for (var f = 0; f < frameCount; f++)
        {
            double sum = 0;
            for (var j = 0; j < Window; j++) sum += x[f * Hop + j] * x[f * Hop + j];
            rms[f] = Math.Sqrt(sum / Window);
        }

        var gate = Gate(rms);

        var pitches = new double[frameCount];
        var cmnd = new double[MaxLag + 2];
        var voiced = 0;
        for (var f = 0; f < frameCount; f++)
        {
            pitches[f] = double.NaN;
            if (rms[f] < gate) continue;

            var start = f * Hop;
            double running = 0;
            var lag = -1;
            for (var tau = 1; tau <= MaxLag + 1; tau++)
            {
                var sum = SquaredDifference(x.Slice(start, Window), x.Slice(start + tau, Window));

                running += sum;
                cmnd[tau] = running == 0 ? 1 : sum * tau / running;
                // The first minimum below threshold is final once its right neighbour is known.
                if (tau > MinLag && cmnd[tau - 1] < YinThreshold &&
                    (tau > MaxLag || cmnd[tau] >= cmnd[tau - 1]))
                {
                    lag = tau - 1;
                    break;
                }
            }

            if (lag < 0) continue;

            // Parabolic interpolation: at 16 kHz a soprano's period is only ~16 samples.
            var (a, b, c) = (cmnd[lag - 1], cmnd[lag], cmnd[lag + 1]);
            var denominator = a - 2 * b + c;
            var refined = lag + (denominator == 0 ? 0 : 0.5 * (a - c) / denominator);
            pitches[f] = 69 + 12 * Math.Log2(SampleRate / refined / 440);
            if (++voiced == MaxSungFrames) break;
        }

        return pitches;
    }

    [MethodImpl(MethodImplOptions.AggressiveOptimization)]
    private static double SquaredDifference(ReadOnlySpan<float> left, ReadOnlySpan<float> right)
    {
        var i = 0;
        double sum = 0;
        if (Vector.IsHardwareAccelerated)
        {
            // Keep float products and accumulate in double precision as in the scalar loop.
            var low = Vector<double>.Zero;
            var high = Vector<double>.Zero;
            for (; i <= left.Length - Vector<float>.Count; i += Vector<float>.Count)
            {
                var delta = new Vector<float>(left[i..]) - new Vector<float>(right[i..]);
                Vector.Widen(delta * delta, out var a, out var b);
                low += a;
                high += b;
            }
            sum = Vector.Sum(low + high);
        }
        for (; i < left.Length; i++)
        {
            var delta = left[i] - right[i];
            sum += delta * delta;
        }
        return sum;
    }

    /// <summary>Loudness below which a frame is silence: relative to the loud part of the recording, so a quiet phone mic
    /// still counts; the 95th percentile ignores clicks.</summary>
    private static double Gate(double[] rms) => Math.Max(1e-3, 0.1 * rms.Order().ElementAt((int)(rms.Length * 0.95)));

    private static IEnumerable<(int Frame, double Pitch)> Voiced(double[] pitches) =>
        pitches.Select((p, i) => (Frame: i, Pitch: p)).Where(x => !double.IsNaN(x.Pitch));

    /// <summary>Tracks and notes shared by MIDI and MusicXML playback timelines.</summary>
    private static (List<(int Id, string Name, string? PartId)> Tracks, List<Note> Notes) ReadNotes(JsonElement root)
    {
        var notes = root.GetProperty("notes").EnumerateArray()
            .Select(n => new Note(
                n.GetProperty("track").GetInt32(),
                n.GetProperty("pitch").GetInt32(),
                n.GetProperty("start").GetDouble(),
                n.GetProperty("start").GetDouble() + n.GetProperty("duration").GetDouble()))
            .ToList();
        var tracks = root.GetProperty("tracks").EnumerateArray()
            .Select(t => (Id: t.GetProperty("id").GetInt32(), Name: t.GetProperty("name").GetString() ?? string.Empty,
                PartId: t.TryGetProperty("partId", out var partId) ? partId.GetString() : null))
            .ToList();
        return (tracks, notes);
    }

    /// <summary>The highest of <paramref name="notes"/> sounding at each frame centre, silent frames left out.</summary>
    private static List<(int Frame, double Pitch)> ReferencePitches(List<Note> notes)
    {
        var end = notes.Count == 0 ? 0 : notes.Max(n => n.End);
        var pitches = new double[(int)Math.Ceiling(end / FrameSeconds)];
        for (var f = 0; f < pitches.Length; f++)
        {
            var time = (f + 0.5) * FrameSeconds;
            var highest = double.NaN;
            foreach (var note in notes)
                if (note.Start <= time && time < note.End && (double.IsNaN(highest) || note.Pitch > highest))
                    highest = note.Pitch;
            pitches[f] = highest;
        }

        return Voiced(pitches).ToList();
    }

    /// <summary>Distance in semitones ignoring the octave, 0..6.</summary>
    private static double PitchDistance(double sung, double reference)
    {
        var d = Math.Abs(sung - reference) % 12;
        return Math.Min(d, 12 - d);
    }

    /// <summary>Signed distance in semitones ignoring the octave, -6..6; negative = flat.</summary>
    private static double SignedPitchDistance(double sung, double reference)
    {
        var d = ((sung - reference) % 12 + 12) % 12;
        return d > 6 ? d - 12 : d;
    }

    /// <summary>
    /// Subsequence DTW of n recording frames against m reference frames: the recording may cover only part of the
    /// reference, so it may start and end anywhere in it. Walks back from the cheapest end; a recording frame matched
    /// to several reference frames keeps its closest distance and its earliest reference frame.
    /// </summary>
    private static (int I, int J, double Distance)[] Align(int n, bool[] changes, Func<int, int, double> cost)
    {
        var m = changes.Length;
        // Backtracking only reads cells written in this call. The first row is never read.
        var direction = ArrayPool<byte>.Shared.Rent(checked(n * m));
        try
        {
            return AlignCore(n, changes, cost, direction);
        }
        finally
        {
            ArrayPool<byte>.Shared.Return(direction);
        }
    }

    private static (int I, int J, double Distance)[] AlignCore(int n, bool[] changes, Func<int, int, double> cost, byte[] direction)
    {
        var m = changes.Length;
        var previous = new double[m];
        var current = new double[m];
        for (var j = 0; j < m; j++) previous[j] = cost(0, j);

        for (var i = 1; i < n; i++)
        {
            // Held pitches and identical chroma vectors have the same cost within a row.
            // Keep every DTW cell and the original tie order for coverage and timing.
            var rowCost = cost(i, 0);
            current[0] = previous[0] + rowCost;
            direction[i * m] = 1;
            for (var j = 1; j < m; j++)
            {
                var (best, step) = (previous[j - 1], (byte)0);
                if (previous[j] < best) (best, step) = (previous[j], (byte)1);
                if (current[j - 1] < best) (best, step) = (current[j - 1], (byte)2);
                if (changes[j]) rowCost = cost(i, j);
                current[j] = best + rowCost;
                direction[i * m + j] = step;
            }

            (previous, current) = (current, previous);
        }

        var end = Array.IndexOf(previous, previous.Min());
        var matches = new (int I, int J, double Distance)[n];
        var bestDistance = double.MaxValue;
        for (int i = n - 1, j = end; ;)
        {
            var distance = cost(i, j);
            if (distance < bestDistance) bestDistance = distance;
            matches[i] = (i, j, bestDistance);
            if (i == 0) break;
            var step = direction[i * m + j];
            if (step != 2) bestDistance = double.MaxValue;
            switch (step)
            {
                case 0: i--; j--; break;
                case 1: i--; break;
                default: j--; break;
            }
        }

        return matches;
    }

    /// <summary>Onset flags: the first reference frame, the frame after a rest, and every frame whose label changes.</summary>
    private static bool[] OnsetsWhere(int[] refFrames, Func<int, bool> sameAsPrevious) =>
        refFrames.Select((frame, j) => j == 0 || frame != refFrames[j - 1] + 1 || !sameAsPrevious(j)).ToArray();

    private static int CoveredFrames((int I, int J, double Distance)[] matches)
    {
        // The DTW path is monotone, so all visits to a column are consecutive.
        var count = 0;
        var previous = -1;
        foreach (var match in matches)
        {
            if (match.J != previous) count++;
            previous = match.J;
        }
        return count;
    }

    private static double Coverage(Timeline timeline, (int I, int J, double Distance)[] matches)
        => (double)CoveredFrames(matches) / timeline.RefFrames.Length;

    private static double PitchFit((int I, int J, double Distance)[] matches) =>
        matches.Average(x => x.Distance <= 0.5 ? 1 : x.Distance <= 1 ? 0.5 : 0);

    private static int FindVoiceShift(List<(int Frame, double Pitch)> sung, List<(int Frame, double Pitch)> reference)
    {
        if (sung.Count < 30 || sung.Select(x => (int)Math.Round(x.Pitch) % 12).Distinct().Count() < 3)
            return 0;

        var recorded = sung.Where((_, i) => i % VoiceShiftSampleStep == 0).Select(x => x.Pitch).ToArray();
        var written = reference.Where((_, i) => i % VoiceShiftSampleStep == 0).Select(x => x.Pitch).ToArray();
        var changes = written.Select((p, j) => j == 0 || p != written[j - 1]).ToArray();
        double Fit(int semitones)
        {
            var matches = Align(recorded.Length, changes, (i, j) => PitchDistance(recorded[i] - semitones, written[j]));
            return PitchFit(matches) * CoveredFrames(matches) / written.Length;
        }

        var baseline = Fit(0);
        var best = Enumerable.Range(-5, 12).Where(x => x != 0)
            .Select(x => (Shift: x, Fit: Fit(x))).OrderByDescending(x => x.Fit).ThenBy(x => Math.Abs(x.Shift)).First();
        return best.Fit >= VoiceShiftMinimumCoverage && best.Fit - baseline >= VoiceShiftMinimumPitchGain ? best.Shift : 0;
    }

    private sealed record MeasureMap(Guid SkillId, ScoreTimelineMetadata Metadata, double Offset)
    {
        // Reference frames are ordered and relative to the selected passage.
        public int[] Positions(int[] frames)
        {
            var bounds = Metadata.MeasuresWithBounds.OrderBy(x => x.Value.Start).ToArray();
            var result = new int[frames.Length];
            for (int j = 0, m = 0; j < frames.Length; j++)
            {
                var time = Offset + (frames[j] + 0.5) * FrameSeconds;
                while (m < bounds.Length && bounds[m].Value.End <= time) m++;
                if (m < bounds.Length && bounds[m].Value.Start <= time) result[j] = bounds[m].Key;
            }
            return result;
        }
    }

    private static PracticeAudioScoreResponse Compare(
        List<(int Frame, double Pitch)> sung, List<(int Frame, double Pitch)> reference, string trackName,
        MeasureMap? map, bool allowShift = true)
    {
        var changes = reference.Select((p, j) => j == 0 || p.Pitch != reference[j - 1].Pitch).ToArray();
        var matches = Align(sung.Count, changes, (i, j) => PitchDistance(sung[i].Pitch, reference[j].Pitch));
        var refFrames = reference.Select(x => x.Frame).ToArray();
        var timeline = new Timeline(
            sung.Select(x => x.Frame).ToArray(), refFrames,
            OnsetsWhere(refFrames, j => reference[j].Pitch == reference[j - 1].Pitch));

        var shift = allowShift ? FindVoiceShift(sung, reference) : 0;
        if (shift != 0)
        {
            var shifted = Align(sung.Count, changes, (i, j) => PitchDistance(sung[i].Pitch - shift, reference[j].Pitch));
            if (Coverage(timeline, shifted) >= VoiceShiftMinimumCoverage
                && PitchFit(shifted) - PitchFit(matches) >= VoiceShiftMinimumPitchGain
                && shifted.Count(x => x.Distance <= VoiceShiftSemitoneTolerance) >= shifted.Length * VoiceShiftMinimumAgreement)
                matches = shifted;
            else
                shift = 0;
        }

        var pitch = PitchFit(matches);
        var stretches = Stretches(timeline, matches).ToList();
        var rhythm = VocalRhythm(stretches.Select(w => ReliableTiming(timeline, w)));
        var coverage = Coverage(timeline, matches);

        var issues = new List<(double Severity, PracticeScoreIssue Issue)>();
        var positions = map?.Positions(refFrames);
        var allIssues = new List<PracticeMeasureIssue>();
        foreach (var stretch in stretches)
        {
            var before = issues.Count;
            // Wrong notes (over two semitones off) are mistakes, not tuning, and are left out of the offset.
            var offsets = stretch.Matches.Select(x => SignedPitchDistance(sung[x.I].Pitch - shift, reference[x.J].Pitch))
                .Where(d => Math.Abs(d) <= 2).ToList();
            if (offsets.Count * 2 >= stretch.Matches.Count && Math.Abs(offsets.Average()) is var offset && offset >= IssueSemitones)
            {
                issues.Add((offset / IssueSemitones, new PracticeScoreIssue(stretch.Start, stretch.End,
                    offsets.Average() < 0 ? PracticeScoreIssue.Flat : PracticeScoreIssue.Sharp, Math.Round(offset, 1))));
            }

            if (TempoIssue(timeline, stretch) is { } tempo) issues.Add(tempo);
            if (positions != null && issues.Count > before)
            {
                var range = stretch.Matches.Select(x => positions[x.J]).Where(m => m > 0).ToArray();
                if (range.Length > 0)
                    foreach (var (_, issue) in issues.Skip(before))
                        allIssues.Add(new PracticeMeasureIssue(issue.Kind, issue.Amount, range[0], range[^1]));
            }
        }

        if (shift != 0)
        {
            allIssues.Add(new PracticeMeasureIssue(PracticeScoreIssue.KeyShift, shift, null, null));
            issues.Add((double.MaxValue, new PracticeScoreIssue(
                Math.Round(sung[0].Frame * FrameSeconds, 1), Math.Round((sung[^1].Frame + 1) * FrameSeconds, 1),
                PracticeScoreIssue.KeyShift, shift)));
        }

        return new PracticeAudioScoreResponse(
            Score: (int)Math.Round(100 * (rhythm.HasValue ? 0.7 * pitch + 0.3 * rhythm.Value : pitch) * coverage),
            PitchScore: (int)Math.Round(100 * pitch),
            RhythmScore: (int)Math.Round(100 * rhythm.GetValueOrDefault()),
            CoveragePercent: (int)Math.Round(100 * coverage),
            TrackName: trackName)
        {
            IsRhythmAvailable = rhythm.HasValue,
            Issues = Worst(issues),
            Analysis = positions != null && map != null
                ? new PracticeScoreAnalysis(map.SkillId,
                    matches.Select(x => positions[x.J]).Where(m => m > 0).Distinct().Order().ToArray(), allIssues.ToArray())
                : null,
        };
    }

    /// <summary>Least-squares line sung time = slope * reference time + b, and the RMS distance from it in seconds.</summary>
    private static (double Slope, double Residual) Fit(double[] refTimes, double[] sungTimes)
    {
        var (meanRef, meanSung) = (refTimes.Average(), sungTimes.Average());
        var variance = refTimes.Sum(t => (t - meanRef) * (t - meanRef));
        if (variance == 0) return (0, 0);

        var slope = refTimes.Zip(sungTimes).Sum(p => (p.First - meanRef) * (p.Second - meanSung)) / variance;
        var intercept = meanSung - slope * meanRef;
        var residual = Math.Sqrt(refTimes.Zip(sungTimes).Average(p => Math.Pow(p.Second - (slope * p.First + intercept), 2)));
        return (slope, residual);
    }

    /// <summary>
    /// The first recording frame matched to each reference onset, as times in seconds. Inside one held note or chord
    /// every alignment costs the same, so DTW places frames there arbitrarily; onsets are where the alignment is
    /// pinned down, and only they are used to judge timing.
    /// </summary>
    private static (double[] RefTimes, double[] SungTimes) Onsets(Timeline timeline, IEnumerable<(int I, int J, double Distance)> matches)
    {
        var onsets = matches.Where(x => timeline.RefOnsets[x.J]).GroupBy(x => x.J).Select(g => g.First()).ToList();
        return (onsets.Select(x => timeline.RefFrames[x.J] * FrameSeconds).ToArray(),
            onsets.Select(x => timeline.SungFrames[x.I] * FrameSeconds).ToArray());
    }

    /// <summary>
    /// Matches grouped by <see cref="IssueSeconds"/> of reference time, keeping groups with a second of recording and
    /// three onsets over two seconds of reference; that is enough to fit a line through the onsets. Start and End are
    /// recording seconds, for issues.
    /// </summary>
    private static IEnumerable<(double[] RefTimes, double[] SungTimes, List<(int I, int J, double Distance)> Matches, double Start, double End)> Stretches(
        Timeline timeline, (int I, int J, double Distance)[] matches) =>
        matches.GroupBy(x => (int)(timeline.RefFrames[x.J] * FrameSeconds / IssueSeconds))
            .Select(g => g.ToList())
            .Where(w => w.Count >= MinVoicedFrames / 2)
            .Select(w =>
            {
                var (refTimes, sungTimes) = Onsets(timeline, w);
                return (RefTimes: refTimes, SungTimes: sungTimes, Matches: w,
                    Start: Math.Round(timeline.SungFrames[w[0].I] * FrameSeconds, 1),
                    End: Math.Round((timeline.SungFrames[w[^1].I] + 1) * FrameSeconds, 1));
            })
            .Where(w => w.RefTimes.Length >= 3 && w.RefTimes[^1] - w.RefTimes[0] >= 2);

    /// <summary>
    /// Steadiness: mean distance of the onsets from each stretch's own line, 0.08 s free (the analysis needs a frame
    /// or so to lock on), zero at 0.38 s. Stability: spread of the stretches' tempos around their median, 10% free,
    /// zero at 50%. A breath or a slowing down costs only the stretches it falls in, instead of adding up over the
    /// whole song. The overall tempo is the performer's choice and is not scored.
    /// </summary>
    private static double Rhythm(Timeline timeline, (int I, int J, double Distance)[] matches)
    {
        var fits = Stretches(timeline, matches).Select(w => Fit(w.RefTimes, w.SungTimes)).ToList();
        if (fits.Count == 0)
        {
            // A recording too short to cut: judge it whole.
            var (refTimes, sungTimes) = Onsets(timeline, matches);
            if (refTimes.Length < 2) return 0;
            var whole = Fit(refTimes, sungTimes);
            if (whole.Slope <= 0) return 0;
            fits.Add(whole);
        }

        var steadiness = Math.Clamp(1 - Math.Max(0, fits.Average(f => f.Residual) - 0.08) / 0.3, 0, 1);

        var median = fits.Select(f => f.Slope).Order().ElementAt(fits.Count / 2);
        if (median <= 0) return 0;
        var spread = Math.Sqrt(fits.Average(f => Math.Pow(f.Slope / median - 1, 2)));
        var stability = Math.Clamp(1 - Math.Max(0, spread - 0.1) / 0.4, 0, 1);

        return steadiness * stability;
    }

    // Score each usable stretch independently so one bad alignment cannot zero the entire recording.
    private static double? VocalRhythm(IEnumerable<(double Slope, double Residual)?> timings)
    {
        var fits = timings.Where(t => t.HasValue).Select(t => t.GetValueOrDefault()).OrderBy(t => t.Slope).ToList();
        if (fits.Count == 0) return null;

        var median = (fits[(fits.Count - 1) / 2].Slope + fits[fits.Count / 2].Slope) / 2;
        return fits.Average(f =>
        {
            var steadiness = Math.Clamp((0.38 - f.Residual) / 0.30, 0, 1);
            if (fits.Count == 1) return steadiness;
            var deviation = Math.Abs(f.Slope / median - 1);
            var stability = Math.Clamp((0.50 - deviation) / 0.40, 0, 1);
            return 0.6 * steadiness + 0.4 * stability;
        });
    }

    private static (double Slope, double Residual)? ReliableTiming(
        Timeline timeline,
        (double[] RefTimes, double[] SungTimes, List<(int I, int J, double Distance)> Matches, double Start, double End) stretch)
    {
        var (slope, residual) = Fit(stretch.RefTimes, stretch.SungTimes);
        // Extreme time warps, inconsistent onsets or a stop cannot establish a reliable local tempo.
        if (slope is < 0.25 or > 4 || residual >= 0.38 || Stops(timeline, stretch.Matches).Any()) return null;
        return (slope, residual);
    }

    /// <summary>A stretch whose local tempo is well off the reference's.</summary>
    private static (double Severity, PracticeScoreIssue Issue)? TempoIssue(
        Timeline timeline,
        (double[] RefTimes, double[] SungTimes, List<(int I, int J, double Distance)> Matches, double Start, double End) stretch)
    {
        if (ReliableTiming(timeline, stretch) is not { } timing) return null;

        // Tempo is inversely proportional to the time taken for the same music.
        var percent = (1 / timing.Slope - 1) * 100;
        if (Math.Abs(percent) < IssueTempoPercent) return null;

        return (Math.Abs(percent) / IssueTempoPercent, new PracticeScoreIssue(stretch.Start, stretch.End,
            percent > 0 ? PracticeScoreIssue.Rushing : PracticeScoreIssue.Dragging, Math.Round(Math.Abs(percent))));
    }

    /// <summary>The <see cref="MaxIssues"/> most severe, in recording order.</summary>
    private static List<PracticeScoreIssue> Worst(IEnumerable<(double Severity, PracticeScoreIssue Issue)> issues) =>
        issues.OrderByDescending(x => x.Severity).Take(MaxIssues).Select(x => x.Issue).OrderBy(x => x.StartSeconds).ToList();
}
