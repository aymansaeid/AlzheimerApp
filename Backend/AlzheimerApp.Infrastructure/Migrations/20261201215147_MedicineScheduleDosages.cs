using System.Collections.Generic;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace AlzheimerApp.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class MedicineScheduleDosages : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<List<string>>(
                name: "ScheduleDosages",
                table: "Medicines",
                type: "text[]",
                nullable: false);

            migrationBuilder.AddColumn<string>(
                name: "Dosage",
                table: "MedicineLogs",
                type: "text",
                nullable: true);

            migrationBuilder.AddColumn<List<string>>(
            name: "ScheduleDosages",
            table: "Medicines",
            type: "text[]",
            nullable: false,
            defaultValueSql: "'{}'");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "ScheduleDosages",
                table: "Medicines");

            migrationBuilder.DropColumn(
                name: "Dosage",
                table: "MedicineLogs");
        }
    }
}
