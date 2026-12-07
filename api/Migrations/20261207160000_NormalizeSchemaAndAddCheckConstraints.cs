using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace WebBanHang.Api.Migrations
{
    /// <inheritdoc />
    public partial class NormalizeSchemaAndAddCheckConstraints : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                -- 1. Đổi customers.date_of_birth từ timestamptz sang date
                ALTER TABLE customers
                ALTER COLUMN date_of_birth TYPE date
                USING (date_of_birth AT TIME ZONE 'Asia/Ho_Chi_Minh')::date;

                -- 2. Chuẩn hóa bảng "Suppliers" -> suppliers (snake_case đồng bộ toàn hệ thống)
                DO $$
                BEGIN
                    IF EXISTS (
                        SELECT 1 FROM information_schema.tables
                        WHERE table_schema = 'public' AND table_name = 'Suppliers'
                    ) AND NOT EXISTS (
                        SELECT 1 FROM information_schema.tables
                        WHERE table_schema = 'public' AND table_name = 'suppliers'
                    ) THEN
                        ALTER TABLE "Suppliers" RENAME TO suppliers;
                    END IF;

                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'SupplierId') THEN
                        ALTER TABLE suppliers RENAME COLUMN "SupplierId" TO supplier_id;
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'SupplierName') THEN
                        ALTER TABLE suppliers RENAME COLUMN "SupplierName" TO supplier_name;
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'Phone') THEN
                        ALTER TABLE suppliers RENAME COLUMN "Phone" TO phone;
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'Email') THEN
                        ALTER TABLE suppliers RENAME COLUMN "Email" TO email;
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'Address') THEN
                        ALTER TABLE suppliers RENAME COLUMN "Address" TO address;
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'CreatedAt') THEN
                        ALTER TABLE suppliers RENAME COLUMN "CreatedAt" TO created_at;
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'DeletedAt') THEN
                        ALTER TABLE suppliers RENAME COLUMN "DeletedAt" TO deleted_at;
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'IsActive') THEN
                        ALTER TABLE suppliers RENAME COLUMN "IsActive" TO is_active;
                    END IF;

                    IF EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'PK_Suppliers') THEN
                        ALTER TABLE suppliers RENAME CONSTRAINT "PK_Suppliers" TO "PK_suppliers";
                    END IF;
                    IF EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'FK_purchase_orders_Suppliers_supplier_id') THEN
                        ALTER TABLE purchase_orders RENAME CONSTRAINT "FK_purchase_orders_Suppliers_supplier_id" TO "FK_purchase_orders_suppliers_supplier_id";
                    END IF;
                END $$;

                -- 3. Bổ sung CHECK constraints cho các cột tiền tệ / số lượng
                DO $$
                DECLARE
                    v_sql text;
                    v_checks text[][] := ARRAY[
                        ['product_variants', 'chk_product_variants_price', 'price >= 0'],
                        ['product_variants', 'chk_product_variants_cost_price', 'cost_price >= 0'],
                        ['purchase_orders', 'chk_purchase_orders_total_cost', 'total_cost >= 0'],
                        ['purchase_order_items', 'chk_purchase_order_items_import_price', 'import_price >= 0'],
                        ['purchase_order_items', 'chk_purchase_order_items_quantity', 'quantity > 0'],
                        ['cart_items', 'chk_cart_items_quantity', 'quantity > 0'],
                        ['promotions', 'chk_promotions_discount_value', 'discount_value >= 0'],
                        ['vouchers', 'chk_vouchers_discount_value', 'discount_value >= 0'],
                        ['vouchers', 'chk_vouchers_min_order_value', 'min_order_value >= 0'],
                        ['vouchers', 'chk_vouchers_max_discount_amount', 'max_discount_amount IS NULL OR max_discount_amount >= 0'],
                        ['vouchers', 'chk_vouchers_used_count', 'used_count >= 0'],
                        ['vouchers', 'chk_vouchers_limit_per_user', 'limit_per_user > 0'],
                        ['orders', 'chk_orders_subtotal_amount', 'subtotal_amount >= 0'],
                        ['orders', 'chk_orders_voucher_discount_amount', 'voucher_discount_amount >= 0'],
                        ['orders', 'chk_orders_total_amount', 'total_amount >= 0'],
                        ['order_items', 'chk_order_items_original_price', 'original_price >= 0'],
                        ['order_items', 'chk_order_items_unit_price', 'unit_price >= 0'],
                        ['order_items', 'chk_order_items_cost_price', 'cost_price >= 0'],
                        ['order_items', 'chk_order_items_promotion_discount', 'promotion_discount >= 0'],
                        ['order_items', 'chk_order_items_total_price', 'total_price >= 0'],
                        ['order_items', 'chk_order_items_quantity', 'quantity > 0'],
                        ['invoices', 'chk_invoices_total_amount', 'total_amount >= 0'],
                        ['employees', 'chk_employees_base_salary', 'base_salary >= 0'],
                        ['employees', 'chk_employees_hourly_rate', 'hourly_rate >= 0']
                    ];
                BEGIN
                    FOR i IN 1 .. array_length(v_checks, 1) LOOP
                        IF NOT EXISTS (
                            SELECT 1 FROM pg_constraint WHERE conname = v_checks[i][2]
                        ) THEN
                            v_sql := format(
                                'ALTER TABLE %I ADD CONSTRAINT %I CHECK (%s)',
                                v_checks[i][1],
                                v_checks[i][2],
                                v_checks[i][3]
                            );
                            EXECUTE v_sql;
                        END IF;
                    END LOOP;
                END $$;
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                ALTER TABLE employees DROP CONSTRAINT IF EXISTS chk_employees_hourly_rate;
                ALTER TABLE employees DROP CONSTRAINT IF EXISTS chk_employees_base_salary;
                ALTER TABLE invoices DROP CONSTRAINT IF EXISTS chk_invoices_total_amount;
                ALTER TABLE order_items DROP CONSTRAINT IF EXISTS chk_order_items_quantity;
                ALTER TABLE order_items DROP CONSTRAINT IF EXISTS chk_order_items_total_price;
                ALTER TABLE order_items DROP CONSTRAINT IF EXISTS chk_order_items_promotion_discount;
                ALTER TABLE order_items DROP CONSTRAINT IF EXISTS chk_order_items_cost_price;
                ALTER TABLE order_items DROP CONSTRAINT IF EXISTS chk_order_items_unit_price;
                ALTER TABLE order_items DROP CONSTRAINT IF EXISTS chk_order_items_original_price;
                ALTER TABLE orders DROP CONSTRAINT IF EXISTS chk_orders_total_amount;
                ALTER TABLE orders DROP CONSTRAINT IF EXISTS chk_orders_voucher_discount_amount;
                ALTER TABLE orders DROP CONSTRAINT IF EXISTS chk_orders_subtotal_amount;
                ALTER TABLE vouchers DROP CONSTRAINT IF EXISTS chk_vouchers_limit_per_user;
                ALTER TABLE vouchers DROP CONSTRAINT IF EXISTS chk_vouchers_used_count;
                ALTER TABLE vouchers DROP CONSTRAINT IF EXISTS chk_vouchers_max_discount_amount;
                ALTER TABLE vouchers DROP CONSTRAINT IF EXISTS chk_vouchers_min_order_value;
                ALTER TABLE vouchers DROP CONSTRAINT IF EXISTS chk_vouchers_discount_value;
                ALTER TABLE promotions DROP CONSTRAINT IF EXISTS chk_promotions_discount_value;
                ALTER TABLE cart_items DROP CONSTRAINT IF EXISTS chk_cart_items_quantity;
                ALTER TABLE purchase_order_items DROP CONSTRAINT IF EXISTS chk_purchase_order_items_quantity;
                ALTER TABLE purchase_order_items DROP CONSTRAINT IF EXISTS chk_purchase_order_items_import_price;
                ALTER TABLE purchase_orders DROP CONSTRAINT IF EXISTS chk_purchase_orders_total_cost;
                ALTER TABLE product_variants DROP CONSTRAINT IF EXISTS chk_product_variants_cost_price;
                ALTER TABLE product_variants DROP CONSTRAINT IF EXISTS chk_product_variants_price;

                DO $$
                BEGIN
                    IF EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'FK_purchase_orders_suppliers_supplier_id') THEN
                        ALTER TABLE purchase_orders RENAME CONSTRAINT "FK_purchase_orders_suppliers_supplier_id" TO "FK_purchase_orders_Suppliers_supplier_id";
                    END IF;
                    IF EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'PK_suppliers') THEN
                        ALTER TABLE suppliers RENAME CONSTRAINT "PK_suppliers" TO "PK_Suppliers";
                    END IF;

                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'supplier_id') THEN
                        ALTER TABLE suppliers RENAME COLUMN supplier_id TO "SupplierId";
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'supplier_name') THEN
                        ALTER TABLE suppliers RENAME COLUMN supplier_name TO "SupplierName";
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'phone') THEN
                        ALTER TABLE suppliers RENAME COLUMN phone TO "Phone";
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'email') THEN
                        ALTER TABLE suppliers RENAME COLUMN email TO "Email";
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'address') THEN
                        ALTER TABLE suppliers RENAME COLUMN address TO "Address";
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'created_at') THEN
                        ALTER TABLE suppliers RENAME COLUMN created_at TO "CreatedAt";
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'deleted_at') THEN
                        ALTER TABLE suppliers RENAME COLUMN deleted_at TO "DeletedAt";
                    END IF;
                    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'suppliers' AND column_name = 'is_active') THEN
                        ALTER TABLE suppliers RENAME COLUMN is_active TO "IsActive";
                    END IF;

                    IF EXISTS (
                        SELECT 1 FROM information_schema.tables
                        WHERE table_schema = 'public' AND table_name = 'suppliers'
                    ) AND NOT EXISTS (
                        SELECT 1 FROM information_schema.tables
                        WHERE table_schema = 'public' AND table_name = 'Suppliers'
                    ) THEN
                        ALTER TABLE suppliers RENAME TO "Suppliers";
                    END IF;
                END $$;

                ALTER TABLE customers
                ALTER COLUMN date_of_birth TYPE timestamp with time zone
                USING date_of_birth::timestamp AT TIME ZONE 'Asia/Ho_Chi_Minh';
                """);
        }
    }
}
