namespace Harmonia.Domain.Common;

/// <summary>
/// Gemini paid-tier prices in USD per million tokens (prompts up to 200k tokens), to estimate what each call
/// would cost. The app runs on the free tier, so this is an estimate, not a bill.
/// shortcut: copied by hand from ai.google.dev/pricing; update when Google changes prices or Gemini__Model changes.
/// </summary>
public static class AiModelPricing
{
    private static readonly Dictionary<string, (decimal Input, decimal Output)> PerMillionTokens = new()
    {
        ["gemini-2.5-pro"] = (1.25m, 10m),
        ["gemini-2.5-flash"] = (0.30m, 2.50m),
        ["gemini-2.5-flash-lite"] = (0.10m, 0.40m),
        ["gemini-2.0-flash"] = (0.10m, 0.40m),
        ["gemini-2.0-flash-lite"] = (0.075m, 0.30m),
    };

    /// <summary>Null when <paramref name="model"/> has no price here.</summary>
    public static decimal? EstimateCostUsd(string model, int inputTokens, int outputTokens) =>
        PerMillionTokens.TryGetValue(model, out var price)
            ? (inputTokens * price.Input + outputTokens * price.Output) / 1_000_000m
            : null;
}
