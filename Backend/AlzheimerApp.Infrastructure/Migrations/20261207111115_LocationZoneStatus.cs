using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace AlzheimerApp.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class LocationZoneStatus : Migration
    {
        /// <inheritdoc />//
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "ZoneStatus",
                table: "LocationLogs",
                type: "integer",
                nullable: false,
                defaultValue: 0);

            // 2 = was outside; otherwise 1 if the patient has an active safe zone, else 0.
            migrationBuilder.Sql(@"
UPDATE ""LocationLogs"" l
SET ""ZoneStatus"" = CASE
    WHEN l.""IsOutsideZone"" THEN 2
    WHEN EXISTS (SELECT 1 FROM ""SafeZones"" z WHERE z.""PatientId"" = l.""PatientId"" AND z.""IsActive"") THEN 1
    ELSE 0
END;");

            migrationBuilder.DropColumn(
                name: "IsOutsideZone",
                table: "LocationLogs");
        }

        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "IsOutsideZone",
                table: "LocationLogs",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.Sql(@"UPDATE ""LocationLogs"" SET ""IsOutsideZone"" = (""ZoneStatus"" = 2);");

            migrationBuilder.DropColumn(
                name: "ZoneStatus",
                table: "LocationLogs");
        }
    }
}
