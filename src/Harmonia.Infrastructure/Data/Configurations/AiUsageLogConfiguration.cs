using Harmonia.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Harmonia.Infrastructure.Data.Configurations;

public class AiUsageLogConfiguration : IEntityTypeConfiguration<AiUsageLog>
{
    public void Configure(EntityTypeBuilder<AiUsageLog> builder)
    {
        builder.Property(x => x.Model).IsRequired().HasMaxLength(100);
        builder.Property(x => x.ErrorCode).HasMaxLength(100);
        // A call costs fractions of a cent, so more decimals than money usually gets.
        builder.Property(x => x.EstimatedCostUsd).HasPrecision(18, 8);

        // Every report filters by date.
        builder.HasIndex(x => x.CreatedAt);

        builder.HasOne(x => x.User)
            .WithMany()
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}
