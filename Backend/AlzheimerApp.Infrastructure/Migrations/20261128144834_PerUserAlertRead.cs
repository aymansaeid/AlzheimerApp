using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace AlzheimerApp.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class PerUserAlertRead : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_AlertHistories_PatientId",
                table: "AlertHistories");

            migrationBuilder.CreateTable(
                name: "AlertReads",
                columns: table => new
                {
                    AlertId = table.Column<Guid>(type: "uuid", nullable: false),
                    UserId = table.Column<Guid>(type: "uuid", nullable: false),
                    ReadAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_AlertReads", x => new { x.AlertId, x.UserId });
                    table.ForeignKey(
                        name: "FK_AlertReads_AlertHistories_AlertId",
                        column: x => x.AlertId,
                        principalTable: "AlertHistories",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_AlertReads_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_AlertHistories_PatientId_SentAt",
                table: "AlertHistories",
                columns: new[] { "PatientId", "SentAt" });

            migrationBuilder.CreateIndex(
                name: "IX_AlertReads_UserId",   
                table: "AlertReads",
                column: "UserId");

            // Alerts already marked read (old global flag) stay read for everyone currently in the care team.
            migrationBuilder.Sql(@"
INSERT INTO ""AlertReads"" (""AlertId"", ""UserId"", ""ReadAt"")
SELECT a.""Id"", pf.""FollowerId"", now()
FROM ""AlertHistories"" a
JOIN ""PatientFollowers"" pf ON pf.""PatientId"" = a.""PatientId""
WHERE a.""IsRead"" = true
ON CONFLICT DO NOTHING;");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "AlertReads");

            migrationBuilder.DropIndex(
                name: "IX_AlertHistories_PatientId_SentAt",
                table: "AlertHistories");

            migrationBuilder.CreateIndex(
                name: "IX_AlertHistories_PatientId",
                table: "AlertHistories",
                column: "PatientId");
        }
    }
}