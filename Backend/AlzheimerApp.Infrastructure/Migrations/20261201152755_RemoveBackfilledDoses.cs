using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace AlzheimerApp.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class RemoveBackfilledDoses : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // Deletes fake "missed" doses that were created retroactively for past days (when a past day was opened
            // after a new time had been added to the medicine). A dose counts as fake if:
            //  - the system auto-marked it Missed and nobody touched it, and
            //  - it was created only after its own day (Turkey time) had already ended.
            // Creation time is read from the UUIDv7 id. Doses the user marked Taken are never deleted.
            migrationBuilder.Sql(@"
DELETE FROM ""MedicineLogs"" l
WHERE l.""Status"" = 2
  AND l.""Note"" = 'System Auto-Update: Patient did not confirm taking this medication.'
  AND substr(l.""Id""::text, 15, 1) = '7'
  AND to_timestamp(('x' || substr(replace(l.""Id""::text, '-', ''), 1, 12))::bit(48)::bigint / 1000.0)
      >= ((date_trunc('day', l.""ScheduledAt"" AT TIME ZONE 'Europe/Istanbul') + interval '1 day') AT TIME ZONE 'Europe/Istanbul');
");
        }

        protected override void Down(MigrationBuilder migrationBuilder)
        {
            // Deleted fake doses are not restored.
        }
    }
}
