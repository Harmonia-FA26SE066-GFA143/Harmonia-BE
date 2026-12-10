namespace Harmonia.Application.DTOs;

/// <summary>Answer of the two calls that create an account: POST api/users and accepting a member registration.</summary>
public class CreatedUserDto : UserDto
{
    /// <summary>False when the first-password email could not be sent; the user then signs in through forgot-password.</summary>
    public bool IsFirstPasswordEmailSent { get; set; }
}
