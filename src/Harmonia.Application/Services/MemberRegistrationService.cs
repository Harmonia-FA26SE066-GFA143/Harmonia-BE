using System.Globalization;
using System.Net;
using System.Text;
using AutoMapper;
using Harmonia.Application.Common.Models;
using Harmonia.Application.DTOs;
using Harmonia.Application.Interfaces.IRepositories;
using Harmonia.Application.Interfaces.IServices;
using Harmonia.Domain.Common;
using Harmonia.Domain.Entities;
using Harmonia.Domain.Enums;

namespace Harmonia.Application.Services;

public class MemberRegistrationService(
    IMemberRegistrationRepository registrationRepository,
    IGenericRepository<Choir> choirRepository,
    IGenericRepository<Skill> skillRepository,
    IMemberSkillRepository memberSkillRepository,
    IMemberProfileRepository memberProfileRepository,
    IUserRepository userRepository,
    IUserService userService,
    INotificationService notificationService,
    IEmailSender emailSender,
    IMapper mapper) : IMemberRegistrationService
{
    public async Task<Result> SubmitAsync(CreateMemberRegistrationRequest request, CancellationToken cancellationToken)
    {
        // The form lists active choirs only; anything else reads as not found.
        if (request.PreferredChoirId is { } choirId
            && await choirRepository.GetByIdAsync(choirId, cancellationToken) is not { IsActive: true })
        {
            return Result.Failure(ErrorCodes.ChoirNotFound);
        }

        // The form lists active skills only; anything else reads as not found, like the choir.
        var skillIds = request.SkillIds ?? [];
        var skills = await GetActiveSkillsAsync(skillIds, cancellationToken);
        if (skills.Count != skillIds.Count)
        {
            return Result.Failure(ErrorCodes.SkillNotFound);
        }

        if (skills.Any(x => x.Gender is { } gender && gender != request.Gender))
        {
            return Result.Failure(ErrorCodes.MemberSkillGenderMismatch);
        }

        var email = request.Email.Trim();

        // Tells the person to sign in instead; this reveals which emails have accounts (accepted 2026-12-10).
        if (await userRepository.ExistsByEmailAsync(email, null, cancellationToken))
        {
            return Result.Failure(ErrorCodes.UserEmailAlreadyExists);
        }

        var registration = await registrationRepository.GetByEmailAsync(email, cancellationToken);
        var isNew = registration is null;
        if (registration is null)
        {
            registration = new MemberRegistration { Id = Guid.NewGuid(), Email = email };
            await registrationRepository.AddAsync(registration, cancellationToken);
        }

        registration.FullName = request.FullName.Trim();
        registration.Phone = TrimToNull(request.Phone);
        registration.SaintName = TrimToNull(request.SaintName);
        registration.Gender = request.Gender;
        registration.Note = TrimToNull(request.Note);
        registration.PreferredChoirId = request.PreferredChoirId;

        // A resubmission replaces the picks; only the difference is written, so the unique index never trips mid-save.
        foreach (var stale in registration.Skills.Where(x => !skillIds.Contains(x.SkillId)).ToList())
        {
            registration.Skills.Remove(stale);
        }

        foreach (var skillId in skillIds.Where(id => registration.Skills.All(x => x.SkillId != id)))
        {
            registration.Skills.Add(new MemberRegistrationSkill
            {
                Id = Guid.NewGuid(), RegistrationId = registration.Id, SkillId = skillId,
            });
        }

        await registrationRepository.SaveChangesAsync(cancellationToken);

        // Only a new row is news to the Admins; a resubmission just refreshes one they already saw.
        if (isNew)
        {
            var adminIds = await userRepository.GetActiveUserIdsByRolesAsync([RoleNames.Admin], cancellationToken);
            await notificationService.SendAsync(
                new SendNotificationRequest(
                    NotificationType.MemberRegistrationSubmitted,
                    "Đăng ký gia nhập mới",
                    $"{registration.FullName} vừa đăng ký gia nhập ca đoàn.",
                    adminIds, nameof(MemberRegistration), registration.Id),
                cancellationToken);
        }

        return Result.Success();
    }

    public async Task<Result<PagedList<MemberRegistrationDto>>> SearchAsync(
        SearchMemberRegistrationsRequest request, CancellationToken cancellationToken)
    {
        var keyword = string.IsNullOrWhiteSpace(request.Keyword) ? null : request.Keyword.Trim();
        var page = await registrationRepository.SearchAsync(keyword, request, cancellationToken);
        var dtos = mapper.Map<List<MemberRegistrationDto>>(page.Items);
        if (dtos.Count > 0)
        {
            await FlagDuplicatesAsync(dtos, cancellationToken);
        }

        return Result<PagedList<MemberRegistrationDto>>.Success(new PagedList<MemberRegistrationDto>(
            dtos, page.PageNumber, page.PageSize, page.TotalCount));
    }

    /// <summary>
    /// Marks rows that may be the same person under another email: the same phone number, or the same full name and
    /// saint name (a full name alone repeats too often in a parish). Compared against every waiting row and account.
    /// </summary>
    private async Task FlagDuplicatesAsync(List<MemberRegistrationDto> dtos, CancellationToken cancellationToken)
    {
        // shortcut: loads every waiting row and account into memory to compare without accents; move to a normalized,
        // indexed column if the parish grows past a few thousand accounts.
        var registrations = await registrationRepository.ListAsync(_ => true, cancellationToken);
        var users = await userRepository.ListAsync(_ => true, cancellationToken);
        var candidates = registrations
            .Select(x => (Kind: "Registration", x.Id, x.FullName, x.Email, x.Phone, x.SaintName))
            .Concat(users.Select(x => (Kind: "User", x.Id, x.FullName, x.Email, x.Phone, x.SaintName)))
            .Select(x => (Row: x, Phone: NormalizePhone(x.Phone), Name: NameKey(x.FullName, x.SaintName)))
            .ToList();

        foreach (var dto in dtos)
        {
            var phone = NormalizePhone(dto.Phone);
            var name = NameKey(dto.FullName, dto.SaintName);
            dto.PossibleDuplicates = candidates
                .Where(x => !(x.Row.Kind == "Registration" && x.Row.Id == dto.Id))
                .Select(x => (x.Row, MatchedOn: phone is not null && x.Phone == phone ? "Phone"
                    : name is not null && x.Name == name ? "Name"
                    : null))
                .Where(x => x.MatchedOn is not null)
                .Select(x => new RegistrationDuplicateDto
                {
                    Kind = x.Row.Kind, Id = x.Row.Id, FullName = x.Row.FullName, Email = x.Row.Email,
                    MatchedOn = x.MatchedOn!,
                })
                .ToList();
        }
    }

    /// <summary>Digits only, with the +84 country code read as the leading 0; null when too short to compare.</summary>
    private static string? NormalizePhone(string? phone)
    {
        var digits = new string((phone ?? string.Empty).Where(char.IsDigit).ToArray());
        if (digits.StartsWith("84", StringComparison.Ordinal) && digits.Length == 11)
        {
            digits = "0" + digits[2..];
        }

        return digits.Length < 9 ? null : digits;
    }

    /// <summary>Full name and saint name without case, accents or extra spaces; null without a saint name.</summary>
    private static string? NameKey(string fullName, string? saintName) =>
        string.IsNullOrWhiteSpace(saintName) || string.IsNullOrWhiteSpace(fullName)
            ? null
            : $"{Fold(saintName)}|{Fold(fullName)}";

    private static string Fold(string value)
    {
        var decomposed = value.Trim().ToLowerInvariant().Replace('đ', 'd').Normalize(NormalizationForm.FormD);
        var letters = decomposed.Where(c => CharUnicodeInfo.GetUnicodeCategory(c) != UnicodeCategory.NonSpacingMark);
        return string.Join(' ', new string(letters.ToArray()).Split(' ', StringSplitOptions.RemoveEmptyEntries));
    }

    public async Task<Result<CreatedUserDto>> AcceptAsync(Guid id, CancellationToken cancellationToken)
    {
        var registration = await registrationRepository.GetWithSkillsAsync(id, cancellationToken);
        if (registration is null)
        {
            return Result<CreatedUserDto>.Failure(ErrorCodes.MemberRegistrationNotFound);
        }

        // Read before the save below cascades the picks away; a skill switched off since the form was sent is dropped.
        var skills = await GetActiveSkillsAsync(registration.Skills.Select(x => x.SkillId).ToList(), cancellationToken);

        // A choir closed since the form was sent takes no requests; the member then starts with no choir.
        var preferredChoirId = registration.PreferredChoirId is { } choirId
            && await choirRepository.GetByIdAsync(choirId, cancellationToken) is { IsActive: true }
                ? registration.PreferredChoirId
                : null;

        // Only staged: CreateAsync saves through the same scoped DbContext, so the account appears and the registration
        // goes in one save. A failed creation saves nothing and keeps it.
        registrationRepository.Remove(registration);

        // Account creation, the first password and its email stay in one place: UserService.
        var result = await userService.CreateAsync(
            new CreateUserRequest
            {
                Email = registration.Email,
                FullName = registration.FullName,
                Phone = registration.Phone,
                SaintName = registration.SaintName,
                Gender = registration.Gender,
                RoleName = RoleNames.ChoirMember,
                PreferredChoirId = preferredChoirId,
            },
            cancellationToken);

        if (result.IsSuccess && skills.Count > 0)
        {
            await DeclareSkillsAsync(result.Value!.Id, skills, cancellationToken);
        }

        return result;
    }

    /// <summary>
    /// Declares the picked skills for the new member as pending, for the director to review like any declaration.
    /// A second save after the account's: a failure here leaves the account, and the member can declare them again.
    /// </summary>
    private async Task DeclareSkillsAsync(Guid userId, List<Skill> skills, CancellationToken cancellationToken)
    {
        var member = await memberProfileRepository.GetByUserIdAsync(userId, cancellationToken);
        if (member is null)
        {
            return;
        }

        var now = DateTime.UtcNow;
        foreach (var skill in skills)
        {
            await memberSkillRepository.AddAsync(
                new MemberSkill
                {
                    Id = Guid.NewGuid(), MemberId = member.Id, SkillId = skill.Id, Status = ApprovalStatus.Pending,
                    DeclaredAt = now,
                },
                cancellationToken);
        }

        await memberSkillRepository.SaveChangesAsync(cancellationToken);
    }

    /// <summary>Active skills in an active category among <paramref name="ids"/>; empty ids skip the query.</summary>
    private async Task<List<Skill>> GetActiveSkillsAsync(List<Guid> ids, CancellationToken cancellationToken) =>
        ids.Count == 0
            ? []
            : await skillRepository.ListAsync(
                x => ids.Contains(x.Id) && x.IsActive && x.Category.IsActive, cancellationToken);

    public async Task<Result> DeleteAsync(
        Guid id, DeleteMemberRegistrationRequest request, CancellationToken cancellationToken)
    {
        var registration = await registrationRepository.GetByIdAsync(id, cancellationToken);
        if (registration is null)
        {
            return Result.Failure(ErrorCodes.MemberRegistrationNotFound);
        }

        registrationRepository.Remove(registration);
        await registrationRepository.SaveChangesAsync(cancellationToken);

        // The result is ignored on purpose: the request is already gone, and the sender logs the failure.
        await emailSender.SendAsync(
            registration.Email,
            "Harmonia - Kết quả xét duyệt đơn đăng ký gia nhập ca đoàn",
            $"<p>Kính gửi Anh/Chị {WebUtility.HtmlEncode(registration.FullName)},</p>"
                + "<p>Trước hết, giáo xứ chân thành cảm ơn Anh/Chị đã quan tâm và gửi đơn đăng ký gia nhập ca đoàn.</p>"
                + "<p>Sau khi xem xét, chúng tôi rất tiếc phải thông báo đơn đăng ký của Anh/Chị "
                + "chưa được chấp thuận vào thời điểm này.</p>"
                + $"<p>Lý do: {WebUtility.HtmlEncode(request.Reason.Trim())}</p>"
                + "<p>Anh/Chị có thể gửi lại đơn khi thấy phù hợp, hoặc liên hệ trực tiếp với giáo xứ nếu cần trao đổi thêm.</p>"
                + "<p>Kính chúc Anh/Chị luôn bình an trong ân sủng của Chúa.</p>",
            cancellationToken);

        return Result.Success();
    }

    private static string? TrimToNull(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}
