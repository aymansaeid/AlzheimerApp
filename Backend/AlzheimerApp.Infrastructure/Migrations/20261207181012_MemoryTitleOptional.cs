using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace AlzheimerApp.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class MemoryTitleOptional : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AlterColumn<string>(
                name: "Title",
                table: "MemoryContents",
                type: "text",
                nullable: true,
                oldClrType: typeof(string),
                oldType: "text");
            migrationBuilder.Sql(@"
UPDATE ""MemoryContents""
SET ""Title"" = NULL
WHERE btrim(""Title"") = ''
   OR ""Title"" IN ('Fotoğraf', 'Ses kaydı', 'Kimlik kartı', 'Anı')
   OR ""Title"" = ""PersonName"";");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AlterColumn<string>(
                name: "Title",
                table: "MemoryContents",
                type: "text",
                nullable: false,
                defaultValue: "",
                oldClrType: typeof(string),
                oldType: "text",
                oldNullable: true);
        }
    }
}
