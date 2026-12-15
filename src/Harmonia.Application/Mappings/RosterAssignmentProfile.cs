using AutoMapper;
using Harmonia.Application.DTOs;
using Harmonia.Domain.Entities;

namespace Harmonia.Application.Mappings;

public class RosterAssignmentProfile : Profile
{
    public RosterAssignmentProfile()
    {
        // SkillName flattens from Skill.Name. Member.MemberSkills must hold only approved skills (see IServiceRosterRepository.GetAssignmentsAsync).
        CreateMap<RosterAssignment, RosterAssignmentDto>()
            .ForMember(d => d.MemberName, o => o.MapFrom(s => s.Member.User.FullName))
            .ForMember(d => d.SongTitle, o => o.MapFrom(s => s.SongListItem != null ? s.SongListItem.Song.Title : null))
            .ForMember(d => d.HasApprovedSkill, o => o.MapFrom(s => s.Member.MemberSkills.Any(ms => ms.SkillId == s.SkillId)))
            .ForMember(d => d.HasRoleConflict, o => o.Ignore())
            .ForMember(d => d.HasRehearsalConflict, o => o.Ignore());

        CreateMap<RosterAssignment, MyAssignmentDto>()
            .ForMember(d => d.SongTitle, o => o.MapFrom(s => s.SongListItem != null ? s.SongListItem.Song.Title : null));
    }
}
