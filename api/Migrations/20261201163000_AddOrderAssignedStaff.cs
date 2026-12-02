using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace WebBanHang.Api.Migrations
{
    /// <inheritdoc />
    public partial class AddOrderAssignedStaff : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                ALTER TABLE orders ADD COLUMN IF NOT EXISTS assigned_staff_id integer NULL;

                CREATE INDEX IF NOT EXISTS "IX_orders_assigned_staff_id" ON orders (assigned_staff_id);

                DO $$
                BEGIN
                    IF NOT EXISTS (
                        SELECT 1 FROM pg_constraint
                        WHERE conname = 'FK_orders_users_assigned_staff_id'
                    ) THEN
                        ALTER TABLE orders
                        ADD CONSTRAINT "FK_orders_users_assigned_staff_id"
                        FOREIGN KEY (assigned_staff_id) REFERENCES users (user_id)
                        ON DELETE SET NULL;
                    END IF;
                END $$;

                -- Backfill an toàn cho dữ liệu cũ: chỉ chuyển quyền sở hữu cho các đơn có người xử lý là Nhân viên (loại Admin)
                UPDATE orders o
                SET assigned_staff_id = o.updated_by_user_id
                WHERE o.assigned_staff_id IS NULL
                  AND o.updated_by_user_id IS NOT NULL
                  AND EXISTS (SELECT 1 FROM employees e WHERE e.employee_id = o.updated_by_user_id)
                  AND NOT EXISTS (SELECT 1 FROM admins a WHERE a.admin_id = o.updated_by_user_id);
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                ALTER TABLE orders DROP CONSTRAINT IF EXISTS "FK_orders_users_assigned_staff_id";
                DROP INDEX IF EXISTS "IX_orders_assigned_staff_id";
                ALTER TABLE orders DROP COLUMN IF EXISTS assigned_staff_id;
                """);
        }
    }
}
