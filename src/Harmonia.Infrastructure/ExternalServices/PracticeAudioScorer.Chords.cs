using System.Buffers;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Common;
using NAudio.Dsp;

namespace Harmonia.Infrastructure.ExternalServices;

/// <summary>
/// Chord scoring of an instrument recording (guitar, organ) against every track of notes.json together:
/// 1. chroma (energy of the 12 pitch classes, octave ignored) per 100 ms frame, by FFT;
/// 2. the reference chroma from the notes sounding at each frame;
/// 3. the key: if the recording as a whole fits another key clearly better, report it and score in that key;
/// 4. align with the same subsequence DTW, on cosine distance;
/// 5. chords = share of frames whose major/minor triad (root and quality) matches the reference's;
///    rhythm = the same per-stretch steadiness as a sung line, with chord changes as the onsets;
/// 6. issues: wrong chords, stops while the reference keeps sounding, the key shift, and tempo.
/// </summary>
public partial class PracticeAudioScorer
{
    // 4096 samples (256 ms) resolve about 4 Hz, a semitone down to around 70 Hz.
    private const int FftExponent = 12;
    private const int FftSize = 1 << FftExponent;
    private const double MinChromaHz = 80;
    private const double MaxChromaHz = 2000;
    // Below this cosine to its best triad a frame is no chord (a single note, a bare interval, noise).
    private const double MinChordFit = 0.6;
    // How much better another key must fit the whole recording before it is called a key shift.
    private const double KeyShiftMargin = 0.05;
    private const double StopSeconds = 1;
    private const double WrongChordShare = 0.4;

    private static readonly int[] PitchClassOfBin = Enumerable.Range(0, FftSize / 2).Select(k =>
    {
        var hz = (double)k * SampleRate / FftSize;
        return hz is < MinChromaHz or > MaxChromaHz ? -1 : (((int)Math.Round(69 + 12 * Math.Log2(hz / 440)) % 12) + 12) % 12;
    }).ToArray();

    private static readonly float[] Hann = Enumerable.Range(0, FftSize)
        .Select(i => (float)FastFourierTransform.HannWindow(i, FftSize)).ToArray();

    /// <summary>The 24 major and minor triads as unit chroma vectors: index r is r major, 12 + r is r minor.</summary>
    private static readonly double[][] Triads = Enumerable.Range(0, 24).Select(t =>
    {
        var root = t % 12;
        var v = new double[12];
        foreach (var interval in new[] { 0, t < 12 ? 4 : 3, 7 }) v[(root + interval) % 12] = 1 / Math.Sqrt(3);
        return v;
    }).ToArray();

    private static Result<PracticeAudioScoreResponse> ScoreChords(
        ReadOnlySpan<float> samples, List<Note> notes, FrameCache frames)
    {
        var played = RecordingChroma(samples);
        if (played.Count < MinVoicedFrames) return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.PracticeAudioUnreadable);

        var reference = frames.Get(null, () => ReferenceChroma(notes));
        if (reference.Count == 0) return Result<PracticeAudioScoreResponse>.Failure(ErrorCodes.PracticeReferenceMissing);

        var shift = KeyShift(played, reference);
        var vectors = played.Select(x => Rotate(x.Chroma, shift)).ToArray();
        var playedChords = vectors.Select(ChordOf).ToArray();
        var referenceChords = reference.Select(x => ChordOf(x.Chroma)).ToArray();

        var changes = reference.Select((x, j) =>
            j == 0 || !x.Chroma.AsSpan().SequenceEqual(reference[j - 1].Chroma)).ToArray();
        var matches = Align(vectors.Length, changes, (i, j) => 1 - Dot(vectors[i], reference[j].Chroma));
        var refFrames = reference.Select(x => x.Frame).ToArray();
        var timeline = new Timeline(
            played.Select(x => x.Frame).ToArray(), refFrames,
            OnsetsWhere(refFrames, j => referenceChords[j] == referenceChords[j - 1]));

        // Only reference frames that are a chord count; a frame between chords or on a single note says nothing.
        double WrongShare(IEnumerable<(int I, int J, double Distance)> pairs, out int counted)
        {
            var judged = pairs.Where(x => referenceChords[x.J] >= 0).ToList();
            counted = judged.Count;
            return counted == 0 ? 1 : (double)judged.Count(x => playedChords[x.I] != referenceChords[x.J]) / counted;
        }

        var chords = 1 - WrongShare(matches, out _);
        var rhythm = Rhythm(timeline, matches);
        var coverage = Coverage(timeline, matches);

        var issues = new List<(double Severity, PracticeScoreIssue Issue)>();
        foreach (var stretch in Stretches(timeline, matches))
        {
            var wrong = WrongShare(stretch.Matches, out var counted);
            if (counted >= MinVoicedFrames / 4 && wrong >= WrongChordShare)
            {
                issues.Add((wrong / WrongChordShare, new PracticeScoreIssue(
                    stretch.Start, stretch.End, PracticeScoreIssue.WrongChord, Math.Round(100 * wrong))));
            }

            if (TempoIssue(timeline, stretch) is { } tempo) issues.Add(tempo);
        }

        issues.AddRange(Stops(timeline, matches));
        if (shift != 0)
        {
            // Always shown: a whole accompaniment in the wrong key matters more than any one stretch.
            issues.Add((double.MaxValue, new PracticeScoreIssue(
                Math.Round(timeline.SungFrames[0] * FrameSeconds, 1),
                Math.Round((timeline.SungFrames[^1] + 1) * FrameSeconds, 1),
                PracticeScoreIssue.KeyShift, shift)));
        }

        return Result<PracticeAudioScoreResponse>.Success(new PracticeAudioScoreResponse(
            Score: (int)Math.Round(100 * (0.6 * chords + 0.4 * rhythm) * coverage),
            PitchScore: null,
            RhythmScore: (int)Math.Round(100 * rhythm),
            CoveragePercent: (int)Math.Round(100 * coverage),
            TrackName: null)
        {
            RecordingKind = PracticeAudioScoreResponse.Instrument,
            ChordScore = (int)Math.Round(100 * chords),
            Issues = Worst(issues),
        });
    }

    /// <summary>Unit chroma per frame, frames every <see cref="Hop"/> samples, silent frames left out.</summary>
    private static List<(int Frame, double[] Chroma)> RecordingChroma(ReadOnlySpan<float> x)
    {
        if (x.Length < FftSize) return [];
        var frameCount = (x.Length - FftSize) / Hop + 1;

        var rms = new double[frameCount];
        for (var f = 0; f < frameCount; f++)
        {
            double sum = 0;
            for (var j = 0; j < FftSize; j++) sum += x[f * Hop + j] * x[f * Hop + j];
            rms[f] = Math.Sqrt(sum / FftSize);
        }

        var gate = Gate(rms);
        var buffer = ArrayPool<Complex>.Shared.Rent(FftSize);
        try
        {
            return AnalyzeFrames(x, rms, gate, buffer);
        }
        finally
        {
            ArrayPool<Complex>.Shared.Return(buffer, clearArray: true);
        }
    }

    private static List<(int Frame, double[] Chroma)> AnalyzeFrames(
        ReadOnlySpan<float> x, double[] rms, double gate, Complex[] buffer)
    {
        var frames = new List<(int Frame, double[] Chroma)>();
        var frameCount = rms.Length;
        for (var f = 0; f < frameCount; f++)
        {
            if (rms[f] < gate) continue;

            for (var j = 0; j < FftSize; j++) buffer[j] = new Complex { X = x[f * Hop + j] * Hann[j], Y = 0 };
            FastFourierTransform.FFT(true, FftExponent, buffer);

            var chroma = new double[12];
            for (var k = 0; k < FftSize / 2; k++)
            {
                if (PitchClassOfBin[k] < 0) continue;
                chroma[PitchClassOfBin[k]] += Math.Sqrt(buffer[k].X * buffer[k].X + buffer[k].Y * buffer[k].Y);
            }

            if (Normalize(chroma)) frames.Add((f, chroma));
            if (frames.Count == MaxSungFrames) break;
        }

        return frames;
    }

    /// <summary>Unit chroma of the notes sounding at each frame centre, every track together; silent frames left out.</summary>
    private static List<(int Frame, double[] Chroma)> ReferenceChroma(List<Note> notes)
    {
        var end = notes.Count == 0 ? 0 : notes.Max(n => n.End);
        var frames = new List<(int Frame, double[] Chroma)>();
        for (var f = 0; f < (int)Math.Ceiling(end / FrameSeconds); f++)
        {
            var time = (f + 0.5) * FrameSeconds;
            var chroma = new double[12];
            foreach (var note in notes)
                if (note.Start <= time && time < note.End) chroma[note.Pitch % 12] += 1;
            if (Normalize(chroma)) frames.Add((f, chroma));
        }

        return frames;
    }

    /// <summary>
    /// Semitones the recording sits above the reference (-5..6), comparing the average chroma of each in all 12
    /// keys; 0 unless another key fits clearly better.
    /// </summary>
    private static int KeyShift(List<(int Frame, double[] Chroma)> played, List<(int Frame, double[] Chroma)> reference)
    {
        double[] Average(List<(int Frame, double[] Chroma)> frames)
        {
            var sum = new double[12];
            foreach (var (_, chroma) in frames)
                for (var pc = 0; pc < 12; pc++) sum[pc] += chroma[pc];
            Normalize(sum);
            return sum;
        }

        var (playedKey, referenceKey) = (Average(played), Average(reference));
        var fits = Enumerable.Range(0, 12).Select(r => Dot(Rotate(playedKey, r), referenceKey)).ToArray();
        var best = Array.IndexOf(fits, fits.Max());
        if (best == 0 || fits[best] - fits[0] < KeyShiftMargin) return 0;
        return best > 6 ? best - 12 : best;
    }

    /// <summary>Moves a chroma down by <paramref name="semitones"/>, so a recording played higher lines up with the reference.</summary>
    private static double[] Rotate(double[] chroma, int semitones) =>
        Enumerable.Range(0, 12).Select(pc => chroma[((pc + semitones) % 12 + 12) % 12]).ToArray();

    /// <summary>Index of the best-fitting triad in <see cref="Triads"/>, or -1 when none fits well enough.</summary>
    private static int ChordOf(double[] chroma)
    {
        var best = -1;
        var bestFit = double.NegativeInfinity;
        for (var i = 0; i < Triads.Length; i++)
        {
            var fit = Dot(Triads[i], chroma);
            if (fit <= bestFit) continue;
            bestFit = fit;
            best = i;
        }
        return bestFit >= MinChordFit ? best : -1;
    }

    /// <summary>
    /// Silences of <see cref="StopSeconds"/> or more in the recording while the reference, matched on both sides,
    /// has no rest in between: the player stopped where the music goes on.
    /// </summary>
    private static IEnumerable<(double Severity, PracticeScoreIssue Issue)> Stops(Timeline timeline, IReadOnlyList<(int I, int J, double Distance)> matches)
    {
        for (var k = 0; k + 1 < matches.Count; k++)
        {
            var (before, after) = (matches[k], matches[k + 1]);
            var gapFrames = timeline.SungFrames[after.I] - timeline.SungFrames[before.I] - 1;
            var referenceGoesOn = timeline.RefFrames[after.J] - timeline.RefFrames[before.J] == after.J - before.J;
            if (gapFrames * FrameSeconds < StopSeconds || !referenceGoesOn) continue;

            // Ranked above a wrong stretch: stopping mid-song is what the choir notices most.
            var seconds = Math.Round(gapFrames * FrameSeconds, 1);
            yield return (2 + seconds, new PracticeScoreIssue(
                Math.Round((timeline.SungFrames[before.I] + 1) * FrameSeconds, 1),
                Math.Round(timeline.SungFrames[after.I] * FrameSeconds, 1),
                PracticeScoreIssue.Stopped, seconds));
        }
    }

    private static double Dot(double[] a, double[] b)
    {
        double sum = 0;
        for (var i = 0; i < a.Length; i++) sum += a[i] * b[i];
        return sum;
    }

    /// <summary>Scales to unit length in place; false for an all-zero vector.</summary>
    private static bool Normalize(double[] v)
    {
        var length = Math.Sqrt(Dot(v, v));
        if (length == 0) return false;
        for (var i = 0; i < v.Length; i++) v[i] /= length;
        return true;
    }
}
