using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;

namespace Harmonia.Application.Interfaces.IServices;

public interface IAuthService
{
    Task<Result<LoginResponse>> LoginAsync(LoginRequest request, CancellationToken cancellationToken);

    /// <summary>Signs in an existing account whose email matches a verified Google ID token; never creates one.</summary>
    Task<Result<LoginResponse>> LoginWithGoogleAsync(GoogleLoginRequest request, CancellationToken cancellationToken);

    Task<Result<LoginResponse>> RefreshTokenAsync(RefreshTokenRequest request, CancellationToken cancellationToken);

    Task<Result> LogoutAsync(LogoutRequest request, CancellationToken cancellationToken);

    Task<Result> LogoutAllAsync(Guid userId, CancellationToken cancellationToken);

    /// <summary>False once the user's role is no longer <paramref name="roleName"/>, the one their access token carries.</summary>
    Task<bool> HasRoleAsync(Guid userId, string roleName, CancellationToken cancellationToken);

    /// <summary>Verifies the current password, sets the new one and signs out every device.</summary>
    Task<Result> ChangePasswordAsync(Guid userId, ChangePasswordRequest request, CancellationToken cancellationToken);

    /// <summary>Always succeeds so callers cannot tell which emails are registered.</summary>
    Task<Result> ForgotPasswordAsync(ForgotPasswordRequest request, CancellationToken cancellationToken);

    /// <summary>Consumes the emailed token, sets the new password and signs out every device.</summary>
    Task<Result> ResetPasswordAsync(ResetPasswordRequest request, CancellationToken cancellationToken);
}
