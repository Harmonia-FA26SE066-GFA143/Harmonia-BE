using Harmonia.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Harmonia.Infrastructure.Data.Configurations;

public class MemberRegistrationSkillConfiguration : IEntityTypeConfiguration<MemberRegistrationSkill>
{
    public void Configure(EntityTypeBuilder<MemberRegistrationSkill> builder)
    {
        builder.HasIndex(x => new { x.RegistrationId, x.SkillId }).IsUnique();

        builder.HasOne(x => x.Registration)
            .WithMany(x => x.Skills)
            .HasForeignKey(x => x.RegistrationId)
            .OnDelete(DeleteBehavior.Cascade);

        // A skill is only deactivated, never deleted; Restrict keeps a stray delete from wiping applicants' picks.
        builder.HasOne(x => x.Skill)
            .WithMany()
            .HasForeignKey(x => x.SkillId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}
