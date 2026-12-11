namespace Harmonia.Application.Common.Models;

/// <summary>Tokens one AI call used, as the model reported them; zero for a call it refused.</summary>
public record AiUsage(string Model, int InputTokens, int OutputTokens);
