using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace WebBanHang.Api.Migrations
{
    /// <inheritdoc />
    public partial class AddOrderLevelPromotions : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                ALTER TABLE promotions ADD COLUMN IF NOT EXISTS scope character varying(20) NOT NULL DEFAULT 'PRODUCT';
                ALTER TABLE promotions ADD COLUMN IF NOT EXISTS min_order_value numeric(18,2) NOT NULL DEFAULT 0;
                ALTER TABLE promotions ADD COLUMN IF NOT EXISTS max_discount_amount numeric(18,2) NULL;

                ALTER TABLE promotions DROP CONSTRAINT IF EXISTS chk_promotions_scope;
                ALTER TABLE promotions ADD CONSTRAINT chk_promotions_scope CHECK (scope IN ('PRODUCT', 'ORDER'));

                ALTER TABLE promotions DROP CONSTRAINT IF EXISTS chk_promotions_min_order_value;
                ALTER TABLE promotions ADD CONSTRAINT chk_promotions_min_order_value CHECK (min_order_value >= 0);

                ALTER TABLE orders ADD COLUMN IF NOT EXISTS order_promotion_id integer NULL;
                ALTER TABLE orders ADD COLUMN IF NOT EXISTS order_promotion_name character varying(200) NULL;
                ALTER TABLE orders ADD COLUMN IF NOT EXISTS order_promotion_discount_amount numeric(18,2) NOT NULL DEFAULT 0;

                ALTER TABLE orders DROP CONSTRAINT IF EXISTS chk_orders_order_promo_discount_amount;
                ALTER TABLE orders ADD CONSTRAINT chk_orders_order_promo_discount_amount CHECK (order_promotion_discount_amount >= 0);

                ALTER TABLE orders DROP CONSTRAINT IF EXISTS fk_orders_promotions_order_promotion_id;
                ALTER TABLE orders ADD CONSTRAINT fk_orders_promotions_order_promotion_id
                    FOREIGN KEY (order_promotion_id) REFERENCES promotions(promotion_id) ON DELETE SET NULL;

                CREATE INDEX IF NOT EXISTS ix_orders_order_promotion_id ON orders (order_promotion_id);
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                DROP INDEX IF EXISTS ix_orders_order_promotion_id;
                ALTER TABLE orders DROP CONSTRAINT IF EXISTS fk_orders_promotions_order_promotion_id;
                ALTER TABLE orders DROP CONSTRAINT IF EXISTS chk_orders_order_promo_discount_amount;
                ALTER TABLE orders DROP COLUMN IF EXISTS order_promotion_discount_amount;
                ALTER TABLE orders DROP COLUMN IF EXISTS order_promotion_name;
                ALTER TABLE orders DROP COLUMN IF EXISTS order_promotion_id;

                ALTER TABLE promotions DROP CONSTRAINT IF EXISTS chk_promotions_min_order_value;
                ALTER TABLE promotions DROP CONSTRAINT IF EXISTS chk_promotions_scope;
                ALTER TABLE promotions DROP COLUMN IF EXISTS max_discount_amount;
                ALTER TABLE promotions DROP COLUMN IF EXISTS min_order_value;
                ALTER TABLE promotions DROP COLUMN IF EXISTS scope;
                """);
        }
    }
}
