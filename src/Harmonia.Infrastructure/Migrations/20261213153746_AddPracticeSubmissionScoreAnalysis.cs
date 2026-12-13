using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Harmonia.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddPracticeSubmissionScoreAnalysis : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "ScoreAnalysisJson",
                table: "PracticeSubmissions",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "ScoreFileRevision",
                table: "PracticeSubmissions",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<Guid>(
                name: "ScoreMaterialId",
                table: "PracticeSubmissions",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.AddColumn<Guid>(
                name: "ScoreVoiceSkillId",
                table: "PracticeSubmissions",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "ScoredAt",
                table: "PracticeSubmissions",
                type: "datetime2",
                nullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_PracticeSubmissions_ScoreMaterialId_ScoreFileRevision_ScoreVoiceSkillId_MemberId",
                table: "PracticeSubmissions",
                columns: new[] { "ScoreMaterialId", "ScoreFileRevision", "ScoreVoiceSkillId", "MemberId" },
                filter: "[ScoreVoiceSkillId] IS NOT NULL");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_PracticeSubmissions_ScoreMaterialId_ScoreFileRevision_ScoreVoiceSkillId_MemberId",
                table: "PracticeSubmissions");

            migrationBuilder.DropColumn(
                name: "ScoreAnalysisJson",
                table: "PracticeSubmissions");

            migrationBuilder.DropColumn(
                name: "ScoreFileRevision",
                table: "PracticeSubmissions");

            migrationBuilder.DropColumn(
                name: "ScoreMaterialId",
                table: "PracticeSubmissions");

            migrationBuilder.DropColumn(
                name: "ScoreVoiceSkillId",
                table: "PracticeSubmissions");

            migrationBuilder.DropColumn(
                name: "ScoredAt",
                table: "PracticeSubmissions");
        }
    }
}
