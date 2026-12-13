using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Harmonia.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddPracticePassagesAndRosterPriority : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "RosterPriority",
                table: "Skills",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "FromMeasure",
                table: "PracticeAssignments",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "ReferenceFileRevision",
                table: "PracticeAssignments",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<Guid>(
                name: "ReferenceMaterialId",
                table: "PracticeAssignments",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "ToMeasure",
                table: "PracticeAssignments",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "TrackVoicePartsJson",
                table: "MusicMaterials",
                type: "nvarchar(max)",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "RosterPriority",
                table: "Skills");

            migrationBuilder.DropColumn(
                name: "FromMeasure",
                table: "PracticeAssignments");

            migrationBuilder.DropColumn(
                name: "ReferenceFileRevision",
                table: "PracticeAssignments");

            migrationBuilder.DropColumn(
                name: "ReferenceMaterialId",
                table: "PracticeAssignments");

            migrationBuilder.DropColumn(
                name: "ToMeasure",
                table: "PracticeAssignments");

            migrationBuilder.DropColumn(
                name: "TrackVoicePartsJson",
                table: "MusicMaterials");
        }
    }
}
