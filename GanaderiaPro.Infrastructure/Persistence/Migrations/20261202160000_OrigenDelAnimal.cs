using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace GanaderiaPro.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class OrigenDelAnimal : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "Origen",
                table: "Animales",
                type: "character varying(20)",
                maxLength: 20,
                nullable: false,
                defaultValue: "Ingreso");

            migrationBuilder.AddColumn<DateOnly>(
                name: "FechaIngreso",
                table: "Animales",
                type: "date",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Procedencia",
                table: "Animales",
                type: "character varying(100)",
                maxLength: 100,
                nullable: true);

            migrationBuilder.AddColumn<Guid>(
                name: "MadreId",
                table: "Animales",
                type: "uuid",
                nullable: true);

            // Los animales que ya estaban se consideran ingresos del día en que se registraron.
            migrationBuilder.Sql(
                "UPDATE \"Animales\" SET \"FechaIngreso\" = CAST(\"FechaRegistro\" AS date) WHERE \"FechaIngreso\" IS NULL;");

            migrationBuilder.CreateIndex(
                name: "IX_Animales_MadreId",
                table: "Animales",
                column: "MadreId");

            migrationBuilder.AddForeignKey(
                name: "FK_Animales_Animales_MadreId",
                table: "Animales",
                column: "MadreId",
                principalTable: "Animales",
                principalColumn: "Id",
                onDelete: ReferentialAction.SetNull);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Animales_Animales_MadreId",
                table: "Animales");

            migrationBuilder.DropIndex(
                name: "IX_Animales_MadreId",
                table: "Animales");

            migrationBuilder.DropColumn(name: "Origen", table: "Animales");
            migrationBuilder.DropColumn(name: "FechaIngreso", table: "Animales");
            migrationBuilder.DropColumn(name: "Procedencia", table: "Animales");
            migrationBuilder.DropColumn(name: "MadreId", table: "Animales");
        }
    }
}
