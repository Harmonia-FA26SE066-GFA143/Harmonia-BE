using System.Text.Json;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Common;
using Harmonia.Infrastructure.ExternalServices;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Logging.Abstractions;
using NAudio.Wave;

namespace Harmonia.Infrastructure.Tests;

/// <summary>Sings sine-wave melodies into a WAV (the decoder that runs without Media Foundation) and scores them.</summary>
public class PracticeAudioScorerTests
{
    private sealed class ScoringHandler(Func<HttpRequestMessage, CancellationToken, Task<byte[]>> read)
        : HttpMessageHandler
    {
        protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
            => new() { Content = new ByteArrayContent(await read(request, cancellationToken)) };
    }

    [Fact]
    public async Task ScoreAsync_DownloadsTogetherAndReusesOnlyTheSameReferenceVersion_Async()
    {
        var ct = TestContext.Current.CancellationToken;
        var audio = Sing(Melody).ToArray();
        var notes = Notes(("Soprano", Melody));
        var audioStarted = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var notesStarted = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var audioCalls = 0;
        var notesCalls = 0;
        using var client = new HttpClient(new ScoringHandler(async (request, token) =>
        {
            if (request.RequestUri!.AbsolutePath == "/audio")
            {
                audioCalls++;
                audioStarted.TrySetResult();
                await notesStarted.Task.WaitAsync(TimeSpan.FromSeconds(5), token);
                return audio;
            }
            notesCalls++;
            notesStarted.TrySetResult();
            await audioStarted.Task.WaitAsync(TimeSpan.FromSeconds(5), token);
            return notes;
        }));
        using var cache = new MemoryCache(new MemoryCacheOptions { SizeLimit = 1024 * 1024 });
        var scorer = new PracticeAudioScorer(client, NullLogger<PracticeAudioScorer>.Instance, cache);
        var materialId = Guid.NewGuid();
        PracticeScoreReferenceOptions Reference(int revision) => new(null, null,
            new Dictionary<string, Guid>(), new HashSet<Guid>()) { NotesKey = (materialId, revision, "notes", null) };

        foreach (var revision in new[] { 1, 1, 2 })
        {
            var result = await scorer.ScoreAsync("https://test.invalid/audio", "take.wav",
                $"https://test.invalid/notes?signature={audioCalls}", false, [], ct, Reference(revision));
            Assert.True(result.IsSuccess, result.Code);
        }
        Assert.Equal(3, audioCalls);
        Assert.Equal(2, notesCalls);
    }

    [Fact]
    public async Task ScoreAsync_InvalidTimelineIsNotCached_Async()
    {
        var ct = TestContext.Current.CancellationToken;
        var calls = 0;
        using var client = new HttpClient(new ScoringHandler((_, _) =>
            Task.FromResult(++calls == 1 ? "{}"u8.ToArray() : Notes(("Soprano", Melody)))));
        using var cache = new MemoryCache(new MemoryCacheOptions());
        var scorer = new PracticeAudioScorer(client, NullLogger<PracticeAudioScorer>.Instance, cache);
        var reference = new PracticeScoreReferenceOptions(null, null, new Dictionary<string, Guid>(), new HashSet<Guid>())
            { NotesKey = (Guid.NewGuid(), 1, "notes", null) };
        const string url = "https://test.invalid/notes";
        var failed = await scorer.ScoreAsync(Sing(Melody), "take.wav", url, false, [], ct, reference);
        Assert.Equal(ErrorCodes.PracticeReferenceMissing, failed.Code);
        var retry = await scorer.ScoreAsync(Sing(Melody), "take.wav", url, false, [], ct, reference);
        Assert.True(retry.IsSuccess, retry.Code);
        Assert.Equal(2, calls);
    }

    // C major arpeggio, half a second per note: moved two semitones it shares no pitch class with itself.
    private static readonly int[] Melody = [60, 64, 67, 72, 67, 64, 60, 64];
    private const double NoteSeconds = 0.5;

    private static MemoryStream Sing(IEnumerable<int> pitches, double transpose = 0, double noteSeconds = NoteSeconds)
    {
        const int rate = 22050;
        var samples = new List<float>();
        foreach (var pitch in pitches)
        {
            if (pitch == -1)
            {
                samples.AddRange(new float[(int)(rate * noteSeconds)]);
                continue;
            }
            var frequency = 440 * Math.Pow(2, (pitch + transpose - 69) / 12.0);
            for (var i = 0; i < rate * noteSeconds; i++) samples.Add((float)(0.5 * Math.Sin(2 * Math.PI * frequency * i / rate)));
        }

        return Wav(samples.ToArray(), rate);
    }

    private static MemoryStream Wav(float[] samples, int rate)
    {
        var stream = new MemoryStream();
        using (var writer = new WaveFileWriter(stream, WaveFormat.CreateIeeeFloatWaveFormat(rate, 1)))
            writer.WriteSamples(samples, 0, samples.Length);
        stream.Position = 0;
        return stream;
    }

    /// <summary>notes.json schema v1, one track per melody.</summary>
    private static byte[] Notes(params (string Name, int[] Pitches)[] tracks) =>
        JsonSerializer.SerializeToUtf8Bytes(new
        {
            schemaVersion = 1,
            tracks = tracks.Select((t, i) => new { id = i, name = t.Name }),
            notes = tracks.SelectMany((t, i) => t.Pitches.Select((p, n) =>
                new { pitch = p, start = n * NoteSeconds, duration = NoteSeconds, velocity = 90, track = i })),
        });

    [Fact]
    public void Score_ExactMelody_ScoresHighAndPicksMatchingTrack()
    {
        int[] bass = [41, 43, 44, 46, 41, 43, 44, 46];

        var result = PracticeAudioScorer.Score(Sing(Melody), "take.wav", Notes(("Bass", bass), ("Soprano", Melody)));

        Assert.True(result.IsSuccess, result.Code);
        Assert.Equal("Soprano", result.Value!.TrackName);
        Assert.True(result.Value.PitchScore >= 90, $"pitch {result.Value.PitchScore}");
        Assert.True(result.Value.Score >= 85, $"score {result.Value.Score}");
        Assert.True(result.Value.CoveragePercent >= 90, $"coverage {result.Value.CoveragePercent}");
    }

    // A second voice that shares no pitch class with Melody at any note.
    private static readonly int[] Harmony = [41, 43, 44, 46, 41, 43, 44, 46];

    [Fact]
    public void Score_SingsAnotherPart_ScoresOwnPartAndReportsWrongPart()
    {
        var result = PracticeAudioScorer.Score(
            Sing(Melody), "take.wav", Notes(("Alto", Harmony), ("Soprano", Melody)), expectedParts: ["Alto"]);

        Assert.True(result.IsSuccess, result.Code);
        Assert.Equal("Alto", result.Value!.TrackName);
        Assert.Equal("Soprano", result.Value.MatchedTrackName);
        Assert.True(result.Value.Score < 50, $"score {result.Value.Score}");
        var issue = result.Value.Issues[0];
        Assert.Equal(PracticeScoreIssue.WrongPart, issue.Kind);
        Assert.True(issue.Amount >= 15, $"amount {issue.Amount}");
    }

    [Theory]
    [InlineData("S.", "Soprano")]
    [InlineData("Sop", "Soprano")]
    [InlineData("Soprano 1", "Soprano")]
    [InlineData("Bè nữ cao", "Soprano")]
    [InlineData("Soprano", "nữ cao")]
    public void Score_HoldsOwnPart_TrackNameMatchesSkill_NoWrongPart(string trackName, string part)
    {
        var result = PracticeAudioScorer.Score(
            Sing(Melody), "take.wav", Notes(("Alto", Harmony), (trackName, Melody)), expectedParts: [part]);

        Assert.True(result.IsSuccess, result.Code);
        Assert.Equal(trackName, result.Value!.TrackName);
        Assert.Null(result.Value.MatchedTrackName);
        Assert.DoesNotContain(result.Value.Issues, x => x.Kind == PracticeScoreIssue.WrongPart);
    }

    [Fact]
    public void Score_KnownOtherPartInWrittenKey_TakesPrecedenceOverShiftedOwnPart()
    {
        var alto = Melody.Select(pitch => pitch - 2).ToArray();

        var result = PracticeAudioScorer.Score(Sing(Melody), "take.wav",
            Notes(("Alto", alto), ("Soprano", Melody)), expectedParts: ["Alto"]);

        Assert.True(result.IsSuccess, result.Code);
        Assert.Equal("Soprano", result.Value!.MatchedTrackName);
        Assert.Contains(result.Value.Issues, x => x.Kind == PracticeScoreIssue.WrongPart);
    }

    [Fact]
    public void Score_TwoOwnParts_ScoresTheOneSung()
    {
        var result = PracticeAudioScorer.Score(
            Sing(Melody), "take.wav", Notes(("Alto", Harmony), ("Soprano", Melody)), expectedParts: ["Alto", "Soprano"]);

        Assert.True(result.IsSuccess, result.Code);
        Assert.Equal("Soprano", result.Value!.TrackName);
        Assert.Null(result.Value.MatchedTrackName);
    }

    [Theory]
    [InlineData("Tenor")]
    [InlineData("Bass")]
    public void Score_NoTrackNamedForPart_FallsBackToBestTrack(string part)
    {
        var result = PracticeAudioScorer.Score(
            Sing(Melody), "take.wav", Notes(("Voice 1", Harmony), ("Voice 2", Melody)), expectedParts: [part]);

        Assert.True(result.IsSuccess, result.Code);
        Assert.Equal("Voice 2", result.Value!.TrackName);
        Assert.Null(result.Value.MatchedTrackName);
    }

    private static byte[] PassageNotes()
    {
        var extended = new[] { 65, 68, 71, 74 }.Concat(Melody).Concat(new[] { 65, 68, 71, 74 }).ToArray();
        return JsonSerializer.SerializeToUtf8Bytes(new
        {
            schemaVersion = 2,
            tracks = new[] { new { id = 0, name = "P1", partId = "P1" } },
            measures = Enumerable.Range(0, 4).Select(i => new { partId = "P1", measureIndex = i, start = 2.0 * i, end = 2.0 * (i + 1) }),
            notes = extended.Select((pitch, i) => new { track = 0, pitch, start = i * NoteSeconds, duration = NoteSeconds }),
        });
    }

    [Fact]
    public async Task ScoreAsync_CachedFramesRespectPassageAndCurrentMapping_Async()
    {
        var ct = TestContext.Current.CancellationToken;
        var notes = PassageNotes();
        using var client = new HttpClient(new ScoringHandler((_, _) => Task.FromResult(notes)));
        using var cache = new MemoryCache(new MemoryCacheOptions { SizeLimit = 1024 * 1024 });
        var scorer = new PracticeAudioScorer(client, NullLogger<PracticeAudioScorer>.Instance, cache);
        var materialId = Guid.NewGuid();
        foreach (var passage in new[] { true, false, true })
        {
            var skill = Guid.NewGuid();
            var reference = new PracticeScoreReferenceOptions(passage ? 2 : null, passage ? 3 : null,
                new Dictionary<string, Guid> { ["P1"] = skill }, new HashSet<Guid> { skill })
                { NotesKey = (materialId, 1, "notes", null) };
            var result = await scorer.ScoreAsync(Sing(Melody), "take.wav", "https://test.invalid/notes",
                false, [], ct, reference);
            Assert.True(result.IsSuccess, result.Code);
            Assert.Equal(skill, result.Value!.Analysis!.SkillId);
            Assert.InRange(result.Value.CoveragePercent, passage ? 90 : 0, passage ? 100 : 55);
        }
    }

    [Fact]
    public async Task ScoreAsync_CachedChordReferenceMatchesUncachedScore_Async()
    {
        var ct = TestContext.Current.CancellationToken;
        var notes = ChordNotes(Progression);
        using var client = new HttpClient(new ScoringHandler((_, _) => Task.FromResult(notes)));
        using var cache = new MemoryCache(new MemoryCacheOptions { SizeLimit = 1024 * 1024 });
        var scorer = new PracticeAudioScorer(client, NullLogger<PracticeAudioScorer>.Instance, cache);
        var reference = new PracticeScoreReferenceOptions(null, null, new Dictionary<string, Guid>(), new HashSet<Guid>())
            { NotesKey = (Guid.NewGuid(), 1, "notes", null) };
        const string url = "https://test.invalid/notes";
        var first = await scorer.ScoreAsync(Strum(Progression), "take.wav", url, true, [], ct, reference);
        Assert.True(first.IsSuccess, first.Code);
        var shifted = Progression.Select(chord => chord.Select(p => p + 2).ToArray()).ToArray();
        var expected = PracticeAudioScorer.Score(Strum(shifted), "take.wav", notes, asInstrument: true);
        var result = await scorer.ScoreAsync(Strum(shifted), "take.wav", url, true, [], ct, reference);
        Assert.True(result.IsSuccess, result.Code);
        Assert.Equal(expected.Value!.Score, result.Value!.Score);
        Assert.Equal(expected.Value.ChordScore, result.Value.ChordScore);
        Assert.Equal(expected.Value.Issues.ToArray(), result.Value.Issues.ToArray());
    }

    [Fact]
    public void Score_MusicXmlPassage_ScoresOnlyTheSelectedMeasuresAndUsesMappedPart()
    {
        var notes = PassageNotes();
        var skillId = Guid.NewGuid();
        var reference = new PracticeScoreReferenceOptions(2, 3, new Dictionary<string, Guid> { ["P1"] = skillId },
            new HashSet<Guid> { skillId });

        var result = PracticeAudioScorer.Score(Sing(Melody), "take.wav", notes, reference: reference);

        Assert.True(result.IsSuccess, result.Code);
        Assert.True(result.Value!.CoveragePercent >= 90);
        Assert.False(result.Value.IsTrackVoicePartUnknown);
        Assert.Equal("P1", result.Value.TrackName);
        Assert.Equal(skillId, result.Value.Analysis!.SkillId);
        Assert.Equal(new[] { 2, 3 }, result.Value.Analysis.CoveredMeasures);
        Assert.DoesNotContain("Analysis", JsonSerializer.Serialize(result.Value));
    }

    [Fact]
    public void Score_StoresEveryFlatStretchBeforeLimitingPublicIssues()
    {
        var skillId = Guid.NewGuid();
        var melody = Enumerable.Repeat(Melody, 8).SelectMany(x => x).ToArray();
        var notes = JsonSerializer.SerializeToUtf8Bytes(new
        {
            schemaVersion = 2,
            tracks = new[] { new { id = 0, name = "Alto", partId = "P1" } },
            measures = Enumerable.Range(0, 16).Select(i => new { partId = "P1", measureIndex = i, start = 2.0 * i, end = 2.0 * (i + 1) }),
            notes = melody.Select((pitch, i) => new { track = 0, pitch, start = i * NoteSeconds, duration = NoteSeconds }),
        });
        var reference = new PracticeScoreReferenceOptions(null, null, new Dictionary<string, Guid>(), new HashSet<Guid> { skillId })
        {
            VoiceNames = new Dictionary<Guid, string> { [skillId] = "Alto" },
        };
        var score = PracticeAudioScorer.Score(Sing(melody, -0.6), "take.wav", notes,
            expectedParts: ["Alto"], reference: reference).Value!;
        Assert.Equal(5, score.Issues.Count);
        Assert.True(score.Analysis!.Issues.Count(i => i.Kind == PracticeScoreIssue.Flat) > 5);
        Assert.Contains(score.Analysis.Issues, i => i.FromMeasure == 1 && i.ToMeasure == 3);
    }

    [Fact]
    public void Score_OctaveLower_IsNotPenalised()
    {
        var result = PracticeAudioScorer.Score(Sing(Melody, transpose: -12), "take.wav", Notes(("Soprano", Melody)));

        Assert.True(result.Value!.PitchScore >= 90, $"pitch {result.Value.PitchScore}");
    }

    [Fact]
    public void Score_TwoSemitonesHigher_ReportsKeyShiftWithoutPitchPenalty()
    {
        var result = PracticeAudioScorer.Score(Sing(Melody, transpose: 2), "take.wav", Notes(("Soprano", Melody)));

        Assert.True(result.Value!.PitchScore >= 90, $"pitch {result.Value.PitchScore}");
        Assert.Contains(result.Value.Issues, x => x is { Kind: PracticeScoreIssue.KeyShift, Amount: 2 });
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void Score_RecordingOnlyCoversBeginning_LimitsTotalToCoverage(bool oneNote)
    {
        var melody = Enumerable.Range(0, 18).SelectMany(_ => Melody).ToArray();
        var clip = oneNote ? Enumerable.Repeat(Melody[0], 6) : melody.Take(6);

        var result = PracticeAudioScorer.Score(Sing(clip), "take.wav", Notes(("Soprano", melody)));

        Assert.True(result.IsSuccess, result.Code);
        Assert.InRange(result.Value!.CoveragePercent, 0, 10);
        Assert.InRange(result.Value.Score, 0, 10);
        Assert.DoesNotContain(result.Value.Issues, x => x.Kind == PracticeScoreIssue.KeyShift);
    }

    [Fact]
    public void Score_ExactMelody_ReportsNoIssues()
    {
        var result = PracticeAudioScorer.Score(Sing(Melody), "take.wav", Notes(("Soprano", Melody)));

        Assert.Empty(result.Value!.Issues);
    }

    [Fact]
    public void Score_SlightlyFlat_ReportsFlatStretch()
    {
        var result = PracticeAudioScorer.Score(Sing(Melody, transpose: -0.6), "take.wav", Notes(("Soprano", Melody)));

        var issue = Assert.Single(result.Value!.Issues, x => x.Kind == "Flat");
        Assert.InRange(issue.Amount, 0.4, 0.8);
    }

    [Fact]
    public void Score_SlowerThanReference_ReportsDragging()
    {
        var result = PracticeAudioScorer.Score(Sing(Melody, noteSeconds: 0.7), "take.wav", Notes(("Soprano", Melody)));

        var issue = Assert.Single(result.Value!.Issues, x => x.Kind == "Dragging");
        Assert.InRange(issue.Amount, 25, 33);
    }

    [Theory]
    [InlineData(1.0, "Dragging", 50)]
    [InlineData(0.3, "Rushing", 67)]
    public void Score_TempoIssue_UsesRelativeSpeed(double seconds, string kind, int expected)
    {
        var result = PracticeAudioScorer.Score(Sing(Melody, noteSeconds: seconds), "take.wav", Notes(("Soprano", Melody)));

        var issue = Assert.Single(result.Value!.Issues, x => x.Kind == kind);
        Assert.InRange(issue.Amount, expected - 5, expected + 5);
    }

    [Fact]
    public void Score_ExtremeTimeStretch_OmitsTempoIssue()
    {
        var result = PracticeAudioScorer.Score(Sing(Melody, noteSeconds: 2.5), "take.wav", Notes(("Soprano", Melody)));

        Assert.DoesNotContain(result.Value!.Issues, x => x.Kind is "Dragging" or "Rushing");
    }

    [Fact]
    public void Score_TwoSustainedPitches_ExcludesUnavailableRhythmFromTotal()
    {
        int[] song = [60, 60, 60, 60, 67, 67, 67, 67];
        var score = PracticeAudioScorer.Score(Sing(song), "take.wav", Notes(("Soprano", song))).Value!;

        Assert.False(score.IsRhythmAvailable);
        Assert.True(score.CoveragePercent >= 40);
        var expected = score.PitchScore!.Value * score.CoveragePercent / 100.0;
        Assert.InRange(Math.Abs(score.Score - expected), 0, 1.5);
    }

    [Fact]
    public void Score_LongPause_StillScoresOtherSteadyStretches()
    {
        var song = Enumerable.Repeat(Melody, 4).SelectMany(x => x).ToArray();
        int[] take = [.. song.Take(14), .. Enumerable.Repeat(-1, 16), .. song.Skip(14)];
        var score = PracticeAudioScorer.Score(Sing(take), "take.wav", Notes(("Soprano", song))).Value!;

        Assert.True(score.IsRhythmAvailable);
        Assert.InRange(score.RhythmScore, 80, 100);
    }

    [Fact]
    public void Score_ExactMelody_ScoresFullRhythm()
    {
        var result = PracticeAudioScorer.Score(Sing(Melody), "take.wav", Notes(("Soprano", Melody)));

        Assert.True(result.Value!.RhythmScore >= 90, $"rhythm {result.Value.RhythmScore}");
    }

    [Fact]
    public void Score_SteadyButMuchSlowerThanReference_IsNotPenalised()
    {
        // The reference tempo is the file's, not the choir's: singing it steadily at almost half speed is fine.
        var song = Enumerable.Repeat(Melody, 4).SelectMany(x => x).ToArray();

        var result = PracticeAudioScorer.Score(Sing(song, noteSeconds: 0.9), "take.wav", Notes(("Soprano", song)));

        Assert.True(result.Value!.RhythmScore >= 80, $"rhythm {result.Value.RhythmScore}");
    }

    [Fact]
    public void Score_TempoLurchingBetweenFastAndSlow_ScoresLowRhythm()
    {
        var song = Enumerable.Repeat(Melody, 4).SelectMany(x => x).ToArray();
        const int rate = 22050;
        var samples = new List<float>();
        for (var n = 0; n < song.Length; n++)
        {
            // Eight notes fast, eight notes slow, and so on.
            var seconds = n / 8 % 2 == 0 ? 0.3 : 0.8;
            var frequency = 440 * Math.Pow(2, (song[n] - 69) / 12.0);
            for (var i = 0; i < rate * seconds; i++) samples.Add((float)(0.5 * Math.Sin(2 * Math.PI * frequency * i / rate)));
        }

        var result = PracticeAudioScorer.Score(Wav(samples.ToArray(), rate), "take.wav", Notes(("Soprano", song)));

        Assert.True(result.Value!.IsRhythmAvailable);
        Assert.InRange(result.Value.RhythmScore, 1, 50);
    }

    // C – G – Am – F three times, bass note first.
    private static readonly int[][] Progression = Enumerable.Repeat(new[]
    {
        new[] { 48, 55, 60, 64 }, new[] { 43, 50, 55, 59 }, new[] { 45, 52, 57, 60 }, new[] { 41, 48, 53, 57 },
    }, 3).SelectMany(x => x).ToArray();
    private const double ChordSeconds = 2;

    /// <summary>Plucked chords: each note with four harmonics, decaying like a strummed string. Null plays silence.</summary>
    private static MemoryStream Strum(IEnumerable<int[]?> chords, double seconds = ChordSeconds)
    {
        const int rate = 22050;
        var samples = new List<float>();
        foreach (var chord in chords)
        {
            for (var i = 0; i < rate * seconds; i++)
            {
                if (chord is null) { samples.Add(0); continue; }
                var t = (double)i / rate;
                var value = chord.Sum(pitch =>
                {
                    var f = 440 * Math.Pow(2, (pitch - 69) / 12.0);
                    return Enumerable.Range(1, 4).Sum(h => Math.Sin(2 * Math.PI * f * h * t) / h);
                });
                samples.Add((float)(0.1 * value * Math.Exp(-1.5 * t)));
            }
        }

        return Wav(samples.ToArray(), rate);
    }

    /// <summary>notes.json schema v1 of a progression: bass notes on one track, the rest on another.</summary>
    private static byte[] ChordNotes(int[][] chords) =>
        JsonSerializer.SerializeToUtf8Bytes(new
        {
            schemaVersion = 1,
            tracks = new[] { new { id = 0, name = "Bass" }, new { id = 1, name = "Upper" } },
            notes = chords.SelectMany((chord, n) => chord.Select((pitch, k) =>
                new { pitch, start = n * ChordSeconds, duration = ChordSeconds, velocity = 90, track = k == 0 ? 0 : 1 })),
        });

    [Fact]
    public void ScoreInstrument_RightChords_ScoresChordsHigh()
    {
        var result = PracticeAudioScorer.Score(Strum(Progression), "take.wav", ChordNotes(Progression), asInstrument: true);

        Assert.True(result.IsSuccess, result.Code);
        var score = result.Value!;
        Assert.Equal("Instrument", score.RecordingKind);
        Assert.Null(score.PitchScore);
        Assert.Null(score.TrackName);
        Assert.True(score.ChordScore >= 80, $"chords {score.ChordScore}");
        Assert.True(score.RhythmScore >= 80, $"rhythm {score.RhythmScore}");
        Assert.DoesNotContain(score.Issues, x => x.Kind is "KeyShift" or "WrongChord" or "Stopped");
    }

    [Fact]
    public void ScoreInstrument_EveryOtherChordWrong_ScoresChordsLow()
    {
        // A tritone away shares at most one note with the right chord.
        var played = Progression.Select((chord, n) => n % 2 == 1 ? chord.Select(p => p + 6).ToArray() : chord);

        var result = PracticeAudioScorer.Score(Strum(played), "take.wav", ChordNotes(Progression), asInstrument: true);

        Assert.True(result.Value!.ChordScore <= 60, $"chords {result.Value.ChordScore}");
        Assert.Contains(result.Value.Issues, x => x.Kind == "WrongChord");
    }

    [Fact]
    public void ScoreInstrument_TwoSemitonesHigher_ReportsKeyShiftAndScoresInThatKey()
    {
        var played = Progression.Select(chord => chord.Select(p => p + 2).ToArray());

        var result = PracticeAudioScorer.Score(Strum(played), "take.wav", ChordNotes(Progression), asInstrument: true);

        Assert.Contains(result.Value!.Issues, x => x is { Kind: "KeyShift", Amount: 2 });
        Assert.True(result.Value.ChordScore >= 80, $"chords {result.Value.ChordScore}");
    }

    [Fact]
    public void ScoreInstrument_StopsForTwoSeconds_ReportsStop()
    {
        int[]?[] played = [.. Progression.Take(6), null, .. Progression.Skip(6)];

        var result = PracticeAudioScorer.Score(Strum(played), "take.wav", ChordNotes(Progression), asInstrument: true);

        var stop = Assert.Single(result.Value!.Issues, x => x.Kind == "Stopped");
        Assert.InRange(stop.Amount, 1.5, 2.5);
        Assert.DoesNotContain(result.Value.Issues, x => x.Kind == "Dragging");
    }

    [Fact]
    public void ScoreInstrument_SteadyButSlower_IsNotPenalised()
    {
        var result = PracticeAudioScorer.Score(Strum(Progression, seconds: 3), "take.wav", ChordNotes(Progression), asInstrument: true);

        Assert.True(result.Value!.RhythmScore >= 80, $"rhythm {result.Value.RhythmScore}");
        Assert.True(result.Value.ChordScore >= 80, $"chords {result.Value.ChordScore}");
    }

    [Fact]
    public void Score_Silence_ReturnsAudioUnreadable()
    {
        var result = PracticeAudioScorer.Score(Wav(new float[22050 * 4], 22050), "take.wav", Notes(("Soprano", Melody)));

        Assert.Equal(ErrorCodes.PracticeAudioUnreadable, result.Code);
    }

    [Fact]
    public void Score_NotAudio_ReturnsAudioUnreadable()
    {
        var result = PracticeAudioScorer.Score(new MemoryStream([1, 2, 3]), "take.wav", Notes(("Soprano", Melody)));

        Assert.Equal(ErrorCodes.PracticeAudioUnreadable, result.Code);
    }
}
