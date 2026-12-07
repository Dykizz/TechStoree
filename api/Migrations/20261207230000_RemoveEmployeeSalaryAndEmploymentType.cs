using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace WebBanHang.Api.Migrations
{
    /// <inheritdoc />
    public partial class RemoveEmployeeSalaryAndEmploymentType : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                ALTER TABLE employees DROP CONSTRAINT IF EXISTS chk_employees_base_salary;
                ALTER TABLE employees DROP CONSTRAINT IF EXISTS chk_employees_hourly_rate;
                ALTER TABLE employees DROP COLUMN IF EXISTS employment_type;
                ALTER TABLE employees DROP COLUMN IF EXISTS base_salary;
                ALTER TABLE employees DROP COLUMN IF EXISTS hourly_rate;
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                ALTER TABLE employees ADD COLUMN IF NOT EXISTS employment_type character varying(20) NOT NULL DEFAULT 'FULL_TIME';
                ALTER TABLE employees ADD COLUMN IF NOT EXISTS base_salary decimal(12,0) NOT NULL DEFAULT 0;
                ALTER TABLE employees ADD COLUMN IF NOT EXISTS hourly_rate decimal(10,0) NOT NULL DEFAULT 0;
                ALTER TABLE employees ADD CONSTRAINT chk_employees_base_salary CHECK (base_salary >= 0);
                ALTER TABLE employees ADD CONSTRAINT chk_employees_hourly_rate CHECK (hourly_rate >= 0);
                """);
        }
    }
}
