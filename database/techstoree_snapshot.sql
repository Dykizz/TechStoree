--
-- PostgreSQL database dump
--

\restrict k6S2fee6qAxf8qan776jSdqkubYA8aL3aeIgvMH8H2yRGjICH5jJWJfSc0JoDfS

-- Dumped from database version 17.11
-- Dumped by pg_dump version 17.11

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

ALTER TABLE IF EXISTS ONLY public.vouchers DROP CONSTRAINT IF EXISTS "FK_vouchers_promotion_campaigns_campaign_id";
ALTER TABLE IF EXISTS ONLY public.users DROP CONSTRAINT IF EXISTS "FK_users_users_created_by_user_id";
ALTER TABLE IF EXISTS ONLY public.user_vouchers DROP CONSTRAINT IF EXISTS "FK_user_vouchers_vouchers_voucher_id";
ALTER TABLE IF EXISTS ONLY public.user_vouchers DROP CONSTRAINT IF EXISTS "FK_user_vouchers_users_user_id";
ALTER TABLE IF EXISTS ONLY public.user_vouchers DROP CONSTRAINT IF EXISTS "FK_user_vouchers_orders_order_id";
ALTER TABLE IF EXISTS ONLY public.user_roles DROP CONSTRAINT IF EXISTS "FK_user_roles_users_user_id";
ALTER TABLE IF EXISTS ONLY public.user_roles DROP CONSTRAINT IF EXISTS "FK_user_roles_users_assigned_by_user_id";
ALTER TABLE IF EXISTS ONLY public.user_roles DROP CONSTRAINT IF EXISTS "FK_user_roles_roles_role_id";
ALTER TABLE IF EXISTS ONLY public.surveys DROP CONSTRAINT IF EXISTS "FK_surveys_vouchers_reward_voucher_id";
ALTER TABLE IF EXISTS ONLY public.survey_questions DROP CONSTRAINT IF EXISTS "FK_survey_questions_surveys_survey_id";
ALTER TABLE IF EXISTS ONLY public.survey_options DROP CONSTRAINT IF EXISTS "FK_survey_options_survey_questions_question_id";
ALTER TABLE IF EXISTS ONLY public.survey_assignments DROP CONSTRAINT IF EXISTS "FK_survey_assignments_users_user_id";
ALTER TABLE IF EXISTS ONLY public.survey_assignments DROP CONSTRAINT IF EXISTS "FK_survey_assignments_surveys_survey_id";
ALTER TABLE IF EXISTS ONLY public.survey_answers DROP CONSTRAINT IF EXISTS "FK_survey_answers_survey_questions_question_id";
ALTER TABLE IF EXISTS ONLY public.survey_answers DROP CONSTRAINT IF EXISTS "FK_survey_answers_survey_options_selected_option_id";
ALTER TABLE IF EXISTS ONLY public.survey_answers DROP CONSTRAINT IF EXISTS "FK_survey_answers_survey_assignments_assignment_id";
ALTER TABLE IF EXISTS ONLY public.role_permissions DROP CONSTRAINT IF EXISTS "FK_role_permissions_roles_role_id";
ALTER TABLE IF EXISTS ONLY public.role_permissions DROP CONSTRAINT IF EXISTS "FK_role_permissions_permissions_permission_id";
ALTER TABLE IF EXISTS ONLY public.reviews DROP CONSTRAINT IF EXISTS "FK_reviews_users_user_id";
ALTER TABLE IF EXISTS ONLY public.reviews DROP CONSTRAINT IF EXISTS "FK_reviews_products_product_id";
ALTER TABLE IF EXISTS ONLY public.reviews DROP CONSTRAINT IF EXISTS "FK_reviews_order_items_order_item_id";
ALTER TABLE IF EXISTS ONLY public.purchase_orders DROP CONSTRAINT IF EXISTS "FK_purchase_orders_users_created_by_user_id";
ALTER TABLE IF EXISTS ONLY public.purchase_orders DROP CONSTRAINT IF EXISTS "FK_purchase_orders_suppliers_supplier_id";
ALTER TABLE IF EXISTS ONLY public.purchase_order_items DROP CONSTRAINT IF EXISTS "FK_purchase_order_items_purchase_orders_purchase_order_id";
ALTER TABLE IF EXISTS ONLY public.purchase_order_items DROP CONSTRAINT IF EXISTS "FK_purchase_order_items_product_variants_variant_id";
ALTER TABLE IF EXISTS ONLY public.products DROP CONSTRAINT IF EXISTS "FK_products_categories_category_id";
ALTER TABLE IF EXISTS ONLY public.product_variants DROP CONSTRAINT IF EXISTS "FK_product_variants_products_product_id";
ALTER TABLE IF EXISTS ONLY public.product_promotions DROP CONSTRAINT IF EXISTS "FK_product_promotions_promotion_campaigns_campaign_id";
ALTER TABLE IF EXISTS ONLY public.product_promotion_variants DROP CONSTRAINT IF EXISTS "FK_product_promotion_variants_product_variants_variant_id";
ALTER TABLE IF EXISTS ONLY public.product_promotion_variants DROP CONSTRAINT IF EXISTS "FK_product_promotion_variants_product_promotions_product_promo~";
ALTER TABLE IF EXISTS ONLY public.orders DROP CONSTRAINT IF EXISTS "FK_orders_vouchers_voucher_id";
ALTER TABLE IF EXISTS ONLY public.orders DROP CONSTRAINT IF EXISTS "FK_orders_users_user_id";
ALTER TABLE IF EXISTS ONLY public.orders DROP CONSTRAINT IF EXISTS "FK_orders_users_updated_by_user_id";
ALTER TABLE IF EXISTS ONLY public.orders DROP CONSTRAINT IF EXISTS "FK_orders_users_assigned_staff_id";
ALTER TABLE IF EXISTS ONLY public.orders DROP CONSTRAINT IF EXISTS "FK_orders_order_promotions_order_promotion_id";
ALTER TABLE IF EXISTS ONLY public.order_promotions DROP CONSTRAINT IF EXISTS "FK_order_promotions_promotion_campaigns_campaign_id";
ALTER TABLE IF EXISTS ONLY public.order_items DROP CONSTRAINT IF EXISTS "FK_order_items_product_variants_variant_id";
ALTER TABLE IF EXISTS ONLY public.order_items DROP CONSTRAINT IF EXISTS "FK_order_items_product_promotions_promotion_id";
ALTER TABLE IF EXISTS ONLY public.order_items DROP CONSTRAINT IF EXISTS "FK_order_items_orders_order_id";
ALTER TABLE IF EXISTS ONLY public.invoices DROP CONSTRAINT IF EXISTS "FK_invoices_users_user_id";
ALTER TABLE IF EXISTS ONLY public.invoices DROP CONSTRAINT IF EXISTS "FK_invoices_orders_order_id";
ALTER TABLE IF EXISTS ONLY public.employees DROP CONSTRAINT IF EXISTS "FK_employees_users_employee_id";
ALTER TABLE IF EXISTS ONLY public.customers DROP CONSTRAINT IF EXISTS "FK_customers_users_customer_id";
ALTER TABLE IF EXISTS ONLY public.carts DROP CONSTRAINT IF EXISTS "FK_carts_users_user_id";
ALTER TABLE IF EXISTS ONLY public.cart_items DROP CONSTRAINT IF EXISTS "FK_cart_items_product_variants_variant_id";
ALTER TABLE IF EXISTS ONLY public.cart_items DROP CONSTRAINT IF EXISTS "FK_cart_items_carts_cart_id";
ALTER TABLE IF EXISTS ONLY public.admins DROP CONSTRAINT IF EXISTS "FK_admins_users_admin_id";
DROP INDEX IF EXISTS public."IX_vouchers_code";
DROP INDEX IF EXISTS public."IX_vouchers_campaign_id";
DROP INDEX IF EXISTS public."IX_users_username";
DROP INDEX IF EXISTS public."IX_users_email";
DROP INDEX IF EXISTS public."IX_users_created_by_user_id";
DROP INDEX IF EXISTS public."IX_user_vouchers_voucher_id";
DROP INDEX IF EXISTS public."IX_user_vouchers_user_id_voucher_id";
DROP INDEX IF EXISTS public."IX_user_vouchers_order_id";
DROP INDEX IF EXISTS public."IX_user_roles_role_id";
DROP INDEX IF EXISTS public."IX_user_roles_assigned_by_user_id";
DROP INDEX IF EXISTS public."IX_surveys_reward_voucher_id";
DROP INDEX IF EXISTS public."IX_survey_questions_survey_id";
DROP INDEX IF EXISTS public."IX_survey_options_question_id";
DROP INDEX IF EXISTS public."IX_survey_assignments_user_id";
DROP INDEX IF EXISTS public."IX_survey_assignments_survey_id_user_id";
DROP INDEX IF EXISTS public."IX_survey_answers_selected_option_id";
DROP INDEX IF EXISTS public."IX_survey_answers_question_id";
DROP INDEX IF EXISTS public."IX_survey_answers_assignment_id_question_id";
DROP INDEX IF EXISTS public."IX_role_permissions_permission_id";
DROP INDEX IF EXISTS public."IX_reviews_user_id";
DROP INDEX IF EXISTS public."IX_reviews_product_id";
DROP INDEX IF EXISTS public."IX_reviews_order_item_id";
DROP INDEX IF EXISTS public."IX_purchase_orders_supplier_id";
DROP INDEX IF EXISTS public."IX_purchase_orders_po_code";
DROP INDEX IF EXISTS public."IX_purchase_orders_created_by_user_id";
DROP INDEX IF EXISTS public."IX_purchase_order_items_variant_id";
DROP INDEX IF EXISTS public."IX_purchase_order_items_purchase_order_id";
DROP INDEX IF EXISTS public."IX_products_category_id";
DROP INDEX IF EXISTS public."IX_product_variants_product_id";
DROP INDEX IF EXISTS public."IX_product_promotions_campaign_id";
DROP INDEX IF EXISTS public."IX_product_promotion_variants_variant_id";
DROP INDEX IF EXISTS public."IX_orders_voucher_id";
DROP INDEX IF EXISTS public."IX_orders_user_id";
DROP INDEX IF EXISTS public."IX_orders_updated_by_user_id";
DROP INDEX IF EXISTS public."IX_orders_order_status";
DROP INDEX IF EXISTS public."IX_orders_order_promotion_id";
DROP INDEX IF EXISTS public."IX_orders_order_code";
DROP INDEX IF EXISTS public."IX_orders_assigned_staff_id";
DROP INDEX IF EXISTS public."IX_order_promotions_campaign_id";
DROP INDEX IF EXISTS public."IX_order_items_variant_id";
DROP INDEX IF EXISTS public."IX_order_items_promotion_id";
DROP INDEX IF EXISTS public."IX_order_items_order_id";
DROP INDEX IF EXISTS public."IX_invoices_user_id";
DROP INDEX IF EXISTS public."IX_invoices_status";
DROP INDEX IF EXISTS public."IX_invoices_order_id";
DROP INDEX IF EXISTS public."IX_invoices_invoice_code";
DROP INDEX IF EXISTS public."IX_employees_employee_code";
DROP INDEX IF EXISTS public."IX_categories_category_name";
DROP INDEX IF EXISTS public."IX_carts_user_id";
DROP INDEX IF EXISTS public."IX_cart_items_variant_id";
DROP INDEX IF EXISTS public."IX_cart_items_cart_id_variant_id";
ALTER TABLE IF EXISTS ONLY public.promotion_campaigns DROP CONSTRAINT IF EXISTS promotion_campaigns_pkey;
ALTER TABLE IF EXISTS ONLY public.order_promotions DROP CONSTRAINT IF EXISTS order_promotions_pkey;
ALTER TABLE IF EXISTS ONLY public.vouchers DROP CONSTRAINT IF EXISTS "PK_vouchers";
ALTER TABLE IF EXISTS ONLY public.users DROP CONSTRAINT IF EXISTS "PK_users";
ALTER TABLE IF EXISTS ONLY public.user_vouchers DROP CONSTRAINT IF EXISTS "PK_user_vouchers";
ALTER TABLE IF EXISTS ONLY public.user_roles DROP CONSTRAINT IF EXISTS "PK_user_roles";
ALTER TABLE IF EXISTS ONLY public.surveys DROP CONSTRAINT IF EXISTS "PK_surveys";
ALTER TABLE IF EXISTS ONLY public.survey_questions DROP CONSTRAINT IF EXISTS "PK_survey_questions";
ALTER TABLE IF EXISTS ONLY public.survey_options DROP CONSTRAINT IF EXISTS "PK_survey_options";
ALTER TABLE IF EXISTS ONLY public.survey_assignments DROP CONSTRAINT IF EXISTS "PK_survey_assignments";
ALTER TABLE IF EXISTS ONLY public.survey_answers DROP CONSTRAINT IF EXISTS "PK_survey_answers";
ALTER TABLE IF EXISTS ONLY public.suppliers DROP CONSTRAINT IF EXISTS "PK_suppliers";
ALTER TABLE IF EXISTS ONLY public.roles DROP CONSTRAINT IF EXISTS "PK_roles";
ALTER TABLE IF EXISTS ONLY public.role_permissions DROP CONSTRAINT IF EXISTS "PK_role_permissions";
ALTER TABLE IF EXISTS ONLY public.reviews DROP CONSTRAINT IF EXISTS "PK_reviews";
ALTER TABLE IF EXISTS ONLY public.purchase_orders DROP CONSTRAINT IF EXISTS "PK_purchase_orders";
ALTER TABLE IF EXISTS ONLY public.purchase_order_items DROP CONSTRAINT IF EXISTS "PK_purchase_order_items";
ALTER TABLE IF EXISTS ONLY public.products DROP CONSTRAINT IF EXISTS "PK_products";
ALTER TABLE IF EXISTS ONLY public.product_variants DROP CONSTRAINT IF EXISTS "PK_product_variants";
ALTER TABLE IF EXISTS ONLY public.product_promotions DROP CONSTRAINT IF EXISTS "PK_product_promotions";
ALTER TABLE IF EXISTS ONLY public.product_promotion_variants DROP CONSTRAINT IF EXISTS "PK_product_promotion_variants";
ALTER TABLE IF EXISTS ONLY public.permissions DROP CONSTRAINT IF EXISTS "PK_permissions";
ALTER TABLE IF EXISTS ONLY public.orders DROP CONSTRAINT IF EXISTS "PK_orders";
ALTER TABLE IF EXISTS ONLY public.order_items DROP CONSTRAINT IF EXISTS "PK_order_items";
ALTER TABLE IF EXISTS ONLY public.invoices DROP CONSTRAINT IF EXISTS "PK_invoices";
ALTER TABLE IF EXISTS ONLY public.employees DROP CONSTRAINT IF EXISTS "PK_employees";
ALTER TABLE IF EXISTS ONLY public.customers DROP CONSTRAINT IF EXISTS "PK_customers";
ALTER TABLE IF EXISTS ONLY public.categories DROP CONSTRAINT IF EXISTS "PK_categories";
ALTER TABLE IF EXISTS ONLY public.carts DROP CONSTRAINT IF EXISTS "PK_carts";
ALTER TABLE IF EXISTS ONLY public.cart_items DROP CONSTRAINT IF EXISTS "PK_cart_items";
ALTER TABLE IF EXISTS ONLY public.admins DROP CONSTRAINT IF EXISTS "PK_admins";
ALTER TABLE IF EXISTS ONLY public."__EFMigrationsHistory" DROP CONSTRAINT IF EXISTS "PK___EFMigrationsHistory";
DROP TABLE IF EXISTS public.vouchers;
DROP TABLE IF EXISTS public.users;
DROP TABLE IF EXISTS public.user_vouchers;
DROP TABLE IF EXISTS public.user_roles;
DROP TABLE IF EXISTS public.surveys;
DROP TABLE IF EXISTS public.survey_questions;
DROP TABLE IF EXISTS public.survey_options;
DROP TABLE IF EXISTS public.survey_assignments;
DROP TABLE IF EXISTS public.survey_answers;
DROP TABLE IF EXISTS public.roles;
DROP TABLE IF EXISTS public.role_permissions;
DROP TABLE IF EXISTS public.reviews;
DROP TABLE IF EXISTS public.purchase_orders;
DROP TABLE IF EXISTS public.purchase_order_items;
DROP TABLE IF EXISTS public.promotion_campaigns;
DROP TABLE IF EXISTS public.products;
DROP TABLE IF EXISTS public.product_variants;
DROP TABLE IF EXISTS public.product_promotions;
DROP TABLE IF EXISTS public.product_promotion_variants;
DROP TABLE IF EXISTS public.permissions;
DROP TABLE IF EXISTS public.orders;
DROP TABLE IF EXISTS public.order_promotions;
DROP TABLE IF EXISTS public.order_items;
DROP TABLE IF EXISTS public.invoices;
DROP TABLE IF EXISTS public.employees;
DROP TABLE IF EXISTS public.customers;
DROP TABLE IF EXISTS public.categories;
DROP TABLE IF EXISTS public.carts;
DROP TABLE IF EXISTS public.cart_items;
DROP TABLE IF EXISTS public.admins;
DROP TABLE IF EXISTS public."__EFMigrationsHistory";
DROP TABLE IF EXISTS public.suppliers;
SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: suppliers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.suppliers (
    supplier_id integer NOT NULL,
    supplier_name character varying(150) NOT NULL,
    phone character varying(20) NOT NULL,
    email character varying(100),
    address character varying(255),
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    deleted_at timestamp with time zone,
    is_active boolean DEFAULT true NOT NULL
);


--
-- Name: Suppliers_SupplierId_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.suppliers ALTER COLUMN supplier_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."Suppliers_SupplierId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: __EFMigrationsHistory; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."__EFMigrationsHistory" (
    "MigrationId" character varying(150) NOT NULL,
    "ProductVersion" character varying(32) NOT NULL
);


--
-- Name: admins; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.admins (
    admin_id integer NOT NULL
);


--
-- Name: cart_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cart_items (
    cart_item_id integer NOT NULL,
    cart_id integer NOT NULL,
    variant_id integer NOT NULL,
    quantity integer NOT NULL,
    added_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_cart_items_quantity CHECK ((quantity > 0))
);


--
-- Name: cart_items_cart_item_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.cart_items ALTER COLUMN cart_item_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.cart_items_cart_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: carts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.carts (
    cart_id integer NOT NULL,
    user_id integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: carts_cart_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.carts ALTER COLUMN cart_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.carts_cart_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: categories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.categories (
    category_id integer NOT NULL,
    category_name character varying(100) NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: categories_category_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.categories ALTER COLUMN category_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.categories_category_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: customers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.customers (
    customer_id integer NOT NULL,
    address character varying(255),
    date_of_birth date,
    tech_interest character varying(100)
);


--
-- Name: employees; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.employees (
    employee_id integer NOT NULL,
    employee_code character varying(20) NOT NULL
);


--
-- Name: invoices; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.invoices (
    invoice_id integer NOT NULL,
    invoice_code character varying(50) NOT NULL,
    order_id integer NOT NULL,
    user_id integer,
    total_amount numeric(18,2) NOT NULL,
    status character varying(30) DEFAULT 'UNPAID'::character varying NOT NULL,
    payment_method character varying(30) DEFAULT 'COD'::character varying NOT NULL,
    paid_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    note character varying(500),
    CONSTRAINT chk_invoices_total_amount CHECK ((total_amount >= (0)::numeric))
);


--
-- Name: invoices_invoice_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.invoices ALTER COLUMN invoice_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.invoices_invoice_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: order_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.order_items (
    order_item_id integer NOT NULL,
    order_id integer NOT NULL,
    variant_id integer NOT NULL,
    product_name character varying(200) NOT NULL,
    variant_name character varying(150) NOT NULL,
    image_url character varying(500),
    original_price numeric(18,2) NOT NULL,
    unit_price numeric(18,2) NOT NULL,
    promotion_id integer,
    promotion_name character varying(200),
    promotion_discount numeric(18,2) DEFAULT 0.0 NOT NULL,
    quantity integer NOT NULL,
    total_price numeric(18,2) NOT NULL,
    is_reviewed boolean DEFAULT false NOT NULL,
    cost_price numeric(12,0) DEFAULT 0 NOT NULL,
    CONSTRAINT chk_order_items_cost_price CHECK ((cost_price >= (0)::numeric)),
    CONSTRAINT chk_order_items_original_price CHECK ((original_price >= (0)::numeric)),
    CONSTRAINT chk_order_items_promotion_discount CHECK ((promotion_discount >= (0)::numeric)),
    CONSTRAINT chk_order_items_quantity CHECK ((quantity > 0)),
    CONSTRAINT chk_order_items_total_price CHECK ((total_price >= (0)::numeric)),
    CONSTRAINT chk_order_items_unit_price CHECK ((unit_price >= (0)::numeric))
);


--
-- Name: order_items_order_item_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.order_items ALTER COLUMN order_item_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.order_items_order_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: order_promotions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.order_promotions (
    order_promotion_id integer NOT NULL,
    campaign_id integer NOT NULL,
    name character varying(200) NOT NULL,
    description text,
    min_order_value numeric(18,2) DEFAULT 0 NOT NULL,
    max_discount_amount numeric(18,2),
    discount_type character varying(20) NOT NULL,
    discount_value numeric(18,2) NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_order_promotions_discount_value CHECK ((discount_value >= (0)::numeric)),
    CONSTRAINT chk_order_promotions_max_discount_amount CHECK (((max_discount_amount IS NULL) OR (max_discount_amount >= (0)::numeric))),
    CONSTRAINT chk_order_promotions_min_order_value CHECK ((min_order_value >= (0)::numeric))
);


--
-- Name: order_promotions_order_promotion_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.order_promotions ALTER COLUMN order_promotion_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.order_promotions_order_promotion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: orders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.orders (
    order_id integer NOT NULL,
    order_code character varying(50) NOT NULL,
    user_id integer,
    receiver_name character varying(100) NOT NULL,
    receiver_phone character varying(20) NOT NULL,
    shipping_address character varying(500) NOT NULL,
    notes character varying(500),
    order_status character varying(30) DEFAULT 'PENDING'::character varying NOT NULL,
    payment_method character varying(30) DEFAULT 'COD'::character varying NOT NULL,
    payment_status character varying(30) DEFAULT 'PENDING'::character varying NOT NULL,
    subtotal_amount numeric(18,2) NOT NULL,
    voucher_id integer,
    voucher_code character varying(50),
    voucher_title character varying(200),
    voucher_discount_amount numeric(18,2) DEFAULT 0.0 NOT NULL,
    total_amount numeric(18,2) NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    paid_at timestamp with time zone,
    cancelled_at timestamp with time zone,
    cancellation_reason character varying(500),
    updated_by_user_id integer,
    assigned_staff_id integer,
    order_promotion_id integer,
    order_promotion_name character varying(200),
    order_promotion_discount_amount numeric(18,2) DEFAULT 0 NOT NULL,
    CONSTRAINT chk_orders_order_promo_discount_amount CHECK ((order_promotion_discount_amount >= (0)::numeric)),
    CONSTRAINT chk_orders_subtotal_amount CHECK ((subtotal_amount >= (0)::numeric)),
    CONSTRAINT chk_orders_total_amount CHECK ((total_amount >= (0)::numeric)),
    CONSTRAINT chk_orders_voucher_discount_amount CHECK ((voucher_discount_amount >= (0)::numeric))
);


--
-- Name: orders_order_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.orders ALTER COLUMN order_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.orders_order_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.permissions (
    permission_id character varying(50) NOT NULL,
    permission_name character varying(100) NOT NULL,
    module character varying(50) NOT NULL,
    description character varying(255)
);


--
-- Name: product_promotion_variants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_promotion_variants (
    product_promotion_id integer NOT NULL,
    variant_id integer NOT NULL
);


--
-- Name: product_promotions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_promotions (
    product_promotion_id integer NOT NULL,
    name character varying(200) NOT NULL,
    description text,
    discount_type character varying(20) NOT NULL,
    discount_value numeric(18,2) NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    campaign_id integer NOT NULL,
    CONSTRAINT chk_product_promotions_discount_value CHECK ((discount_value >= (0)::numeric))
);


--
-- Name: product_variants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_variants (
    variant_id integer NOT NULL,
    product_id integer NOT NULL,
    variant_name character varying(150) NOT NULL,
    price numeric(12,0) NOT NULL,
    stock_quantity integer DEFAULT 0 NOT NULL,
    image_url character varying(500),
    attributes jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    cost_price numeric(12,0) DEFAULT 0 NOT NULL,
    CONSTRAINT chk_product_variants_cost_price CHECK ((cost_price >= (0)::numeric)),
    CONSTRAINT chk_product_variants_price CHECK ((price >= (0)::numeric)),
    CONSTRAINT chk_product_variants_stock_quantity CHECK ((stock_quantity >= 0))
);


--
-- Name: product_variants_variant_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.product_variants ALTER COLUMN variant_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.product_variants_variant_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.products (
    product_id integer NOT NULL,
    product_name character varying(200) NOT NULL,
    category_id integer NOT NULL,
    description text,
    image_url character varying(500),
    variant_attributes jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    is_active boolean DEFAULT true NOT NULL
);


--
-- Name: products_product_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.products ALTER COLUMN product_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.products_product_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: promotion_campaigns; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.promotion_campaigns (
    campaign_id integer NOT NULL,
    name character varying(200) NOT NULL,
    description character varying(1000),
    start_date timestamp with time zone NOT NULL,
    end_date timestamp with time zone NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_promotion_campaigns_dates CHECK ((end_date > start_date))
);


--
-- Name: promotion_campaigns_campaign_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.promotion_campaigns ALTER COLUMN campaign_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.promotion_campaigns_campaign_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: promotions_promotion_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.product_promotions ALTER COLUMN product_promotion_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.promotions_promotion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: purchase_order_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.purchase_order_items (
    po_item_id integer NOT NULL,
    purchase_order_id integer NOT NULL,
    variant_id integer NOT NULL,
    import_price numeric(12,0) NOT NULL,
    quantity integer NOT NULL,
    CONSTRAINT chk_purchase_order_items_import_price CHECK ((import_price >= (0)::numeric)),
    CONSTRAINT chk_purchase_order_items_quantity CHECK ((quantity > 0))
);


--
-- Name: purchase_order_items_po_item_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.purchase_order_items ALTER COLUMN po_item_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.purchase_order_items_po_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: purchase_orders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.purchase_orders (
    purchase_order_id integer NOT NULL,
    po_code character varying(30) NOT NULL,
    supplier_id integer NOT NULL,
    created_by_user_id integer NOT NULL,
    total_cost numeric(12,0) NOT NULL,
    status character varying(30) DEFAULT 'DRAFT'::character varying NOT NULL,
    note text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_purchase_orders_total_cost CHECK ((total_cost >= (0)::numeric))
);


--
-- Name: purchase_orders_purchase_order_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.purchase_orders ALTER COLUMN purchase_order_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.purchase_orders_purchase_order_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: reviews; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.reviews (
    review_id integer NOT NULL,
    user_id integer NOT NULL,
    product_id integer NOT NULL,
    order_item_id integer NOT NULL,
    rating numeric(2,1) NOT NULL,
    comment character varying(1000),
    image_urls jsonb NOT NULL,
    reply_content character varying(1000),
    replied_at timestamp with time zone,
    is_hidden boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone,
    CONSTRAINT chk_reviews_rating_range_and_step CHECK (((rating >= 1.0) AND (rating <= 5.0) AND (mod((rating * (10)::numeric), (5)::numeric) = (0)::numeric)))
);


--
-- Name: reviews_review_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.reviews ALTER COLUMN review_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.reviews_review_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: role_permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.role_permissions (
    role_id character varying(50) NOT NULL,
    permission_id character varying(50) NOT NULL,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.roles (
    role_id character varying(50) NOT NULL,
    role_name character varying(100) NOT NULL,
    description character varying(255),
    is_system boolean DEFAULT false NOT NULL
);


--
-- Name: survey_answers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.survey_answers (
    assignment_id integer NOT NULL,
    question_id integer NOT NULL,
    selected_option_id integer,
    text_answer text,
    answer_id integer NOT NULL,
    CONSTRAINT chk_survey_answer_content CHECK (((selected_option_id IS NOT NULL) OR (text_answer IS NOT NULL)))
);


--
-- Name: survey_answers_answer_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.survey_answers ALTER COLUMN answer_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.survey_answers_answer_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: survey_assignments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.survey_assignments (
    assignment_id integer NOT NULL,
    survey_id integer NOT NULL,
    user_id integer NOT NULL,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    completed_at timestamp with time zone,
    is_notified boolean DEFAULT false NOT NULL,
    notified_at timestamp with time zone
);


--
-- Name: survey_assignments_assignment_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.survey_assignments ALTER COLUMN assignment_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.survey_assignments_assignment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: survey_options; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.survey_options (
    option_id integer NOT NULL,
    question_id integer NOT NULL,
    option_text character varying(255) NOT NULL,
    order_num integer DEFAULT 1 NOT NULL
);


--
-- Name: survey_options_option_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.survey_options ALTER COLUMN option_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.survey_options_option_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: survey_questions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.survey_questions (
    question_id integer NOT NULL,
    survey_id integer NOT NULL,
    question_text text NOT NULL,
    question_type character varying(20) DEFAULT 'SINGLE_CHOICE'::character varying NOT NULL,
    is_required boolean DEFAULT true NOT NULL,
    order_num integer DEFAULT 1 NOT NULL
);


--
-- Name: survey_questions_question_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.survey_questions ALTER COLUMN question_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.survey_questions_question_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: surveys; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.surveys (
    survey_id integer NOT NULL,
    title character varying(255) NOT NULL,
    description text,
    reward_voucher_id integer,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    start_at timestamp with time zone,
    expired_at timestamp with time zone
);


--
-- Name: surveys_survey_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.surveys ALTER COLUMN survey_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.surveys_survey_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: user_roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_roles (
    user_id integer NOT NULL,
    role_id character varying(50) NOT NULL,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    assigned_by_user_id integer
);


--
-- Name: user_vouchers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_vouchers (
    user_voucher_id integer NOT NULL,
    user_id integer NOT NULL,
    voucher_id integer NOT NULL,
    assigned_type character varying(50) DEFAULT 'CLAIMED'::character varying NOT NULL,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    is_used boolean DEFAULT false NOT NULL,
    used_at timestamp with time zone,
    order_id integer
);


--
-- Name: user_vouchers_user_voucher_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.user_vouchers ALTER COLUMN user_voucher_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.user_vouchers_user_voucher_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    user_id integer NOT NULL,
    username character varying(50) NOT NULL,
    password_hash character varying(255) NOT NULL,
    email character varying(100) NOT NULL,
    full_name character varying(100) NOT NULL,
    phone character varying(15),
    is_locked boolean NOT NULL,
    created_at timestamp with time zone NOT NULL,
    refresh_token character varying(255),
    refresh_token_expiry_time timestamp with time zone,
    created_by_user_id integer
);


--
-- Name: users_user_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.users ALTER COLUMN user_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.users_user_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: vouchers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vouchers (
    voucher_id integer NOT NULL,
    code character varying(50) NOT NULL,
    title character varying(200) NOT NULL,
    description character varying(1000),
    discount_type character varying(20) NOT NULL,
    discount_value numeric(18,2) NOT NULL,
    min_order_value numeric(18,2) DEFAULT 0.0 NOT NULL,
    max_discount_amount numeric(18,2),
    usage_limit integer,
    used_count integer DEFAULT 0 NOT NULL,
    limit_per_user integer DEFAULT 1 NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    is_public boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    campaign_id integer NOT NULL,
    CONSTRAINT chk_vouchers_discount_value CHECK ((discount_value >= (0)::numeric)),
    CONSTRAINT chk_vouchers_limit_per_user CHECK ((limit_per_user > 0)),
    CONSTRAINT chk_vouchers_max_discount_amount CHECK (((max_discount_amount IS NULL) OR (max_discount_amount >= (0)::numeric))),
    CONSTRAINT chk_vouchers_min_order_value CHECK ((min_order_value >= (0)::numeric)),
    CONSTRAINT chk_vouchers_used_count CHECK ((used_count >= 0))
);


--
-- Name: vouchers_voucher_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.vouchers ALTER COLUMN voucher_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.vouchers_voucher_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Data for Name: __EFMigrationsHistory; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."__EFMigrationsHistory" ("MigrationId", "ProductVersion") FROM stdin;
20260921152746_InitialRolesAndUsers	10.0.12
20260921163044_AddRefreshTokenToUser	10.0.12
20260921173500_AddSupplierTableWithSoftDelete	10.0.12
20260922064127_AddCategoryTable	10.0.12
20260922073412_AddProductAndVariantTablesWithDynamicAttributes	10.0.12
20260923083715_AddIsActiveToProductsAndVariants	10.0.12
20260925041834_AddPurchaseOrderAndItemTables	10.0.12
20260925143606_AddCartAndCartItemTables	10.0.12
20260925170312_AddPromotionTable	10.0.12
20260926082952_AddVoucherAndUserVoucherTables	10.0.12
20260926103756_AddOrderAndOrderItemTables	10.0.12
20260926143040_AddStockQuantityCheckConstraint	10.0.12
20261003024358_AddSurveyModule	10.0.12
20261007034156_SupportMultiRoles	10.0.12
20261007044724_AddAuditTrackingFields	10.0.12
20261007170917_AddDynamicRolesAndPermissions	10.0.12
20261015141739_AddInvoiceModule	10.0.12
20261015160208_SupportMultiChoiceSurveyQuestions	10.0.12
20261018161038_SplitUserEntities	10.0.12
20261021094418_AddProductReviewTableWithHalfStarRating	10.0.12
20261116042927_AddCostPriceTracking	10.0.12
20261201163000_AddOrderAssignedStaff	10.0.12
20261207160000_NormalizeSchemaAndAddCheckConstraints	10.0.12
20261207230000_RemoveEmployeeSalaryAndEmploymentType	10.0.12
20261211140000_AddOrderLevelPromotions	10.0.12
20261213182316_SplitPromotionsIntoTwoTierSchema	10.0.12
\.


--
-- Data for Name: admins; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.admins (admin_id) FROM stdin;
1
\.


--
-- Data for Name: cart_items; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.cart_items (cart_item_id, cart_id, variant_id, quantity, added_at) FROM stdin;
\.


--
-- Data for Name: carts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.carts (cart_id, user_id, created_at, updated_at) FROM stdin;
2	2	2026-10-18 15:35:16.041148+00	2026-10-18 15:35:16.041148+00
4	3	2026-10-18 15:44:39.926983+00	2026-10-18 15:44:39.926983+00
5	7	2026-10-23 03:48:58.902978+00	2026-10-23 03:48:58.90309+00
6	15	2026-11-19 00:49:01.744328+00	2026-11-19 00:52:57.99697+00
7	16	2026-11-19 01:10:24.14707+00	2026-11-19 01:10:24.14707+00
8	17	2026-11-19 01:14:18.384045+00	2026-11-19 01:15:28.646601+00
1	1	2026-10-18 15:34:43.025071+00	2026-11-30 14:12:23.109845+00
3	5	2026-10-18 15:35:40.635738+00	2026-12-11 14:17:18.79427+00
\.


--
-- Data for Name: categories; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.categories (category_id, category_name, created_at) FROM stdin;
2	Tai nghe & Âm thanh	2026-01-01 00:00:00+00
1	Laptop & Máy tính xách tay	2026-01-01 00:00:00+00
3	Bàn phím cơ & Chuột Gaming	2026-01-01 00:00:00+00
5	Màn hình đồ họa & Gaming	2026-01-01 00:00:00+00
6	Phụ kiện Cáp sạc & Pin dự phòng	2026-01-01 00:00:00+00
7	Điện thoại	2026-10-22 12:35:20.478274+00
4	Nhà thông minh (SmartHome)	2026-01-01 00:00:00+00
\.


--
-- Data for Name: customers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.customers (customer_id, address, date_of_birth, tech_interest) FROM stdin;
5	123 Nguyễn Trãi	2005-12-07	AUDIO_STUDIO
7	Thủ Đức	2005-01-01	Lập trình & AI
15	1A	2005-09-06	SMARTHOME
16	\N	\N	\N
17	273 An Dương Vương	2000-01-01	AUDIO_STUDIO
\.


--
-- Data for Name: employees; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.employees (employee_id, employee_code) FROM stdin;
2	NVkho01
3	NVsales01
4	NVcrm01
6	NV261020084348
8	NV261103070446
\.


--
-- Data for Name: invoices; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.invoices (invoice_id, invoice_code, order_id, user_id, total_amount, status, payment_method, paid_at, created_at, note) FROM stdin;
8	INV-ORD-20261023-07ADE7	8	5	10190000.00	CANCELLED	COD	\N	2026-10-23 00:12:44.836109+00	\N
9	INV-ORD-20261023-EF3B38	9	5	871200.00	CANCELLED	COD	\N	2026-10-23 00:14:21.341464+00	\N
30	INV-2026Q3-001	31	15	160050000.00	PAID	BANK_TRANSFER	2026-01-12 07:00:00+00	2026-01-12 03:00:00+00	Hóa đơn bán hàng Q3/2026
13	INV-ORD-20261027-DAF6C6	13	5	2863200.00	PAID	COD	2026-01-25 07:00:00+00	2026-01-25 03:00:00+00	\N
32	INV-2026Q3-003	33	17	86450000.00	PAID	COD	2026-02-08 07:00:00+00	2026-02-08 03:00:00+00	Hóa đơn bán hàng Q3/2026
33	INV-2026Q3-004	34	5	65940000.00	PAID	COD	2026-02-16 07:00:00+00	2026-02-16 03:00:00+00	Hóa đơn bán hàng Q3/2026
29	INV-2026Q2-006	30	7	24170000.00	PAID	COD	2026-02-24 07:00:00+00	2026-02-24 03:00:00+00	Hóa đơn bán hàng Q2/2026
5	INV-ORD-20261022-D9514D	5	5	7446000.00	PAID	COD	2026-02-27 07:00:00+00	2026-02-27 03:00:00+00	\N
24	INV-2026Q2-001	25	7	75360000.00	PAID	BANK_TRANSFER	2026-03-06 07:00:00+00	2026-03-06 03:00:00+00	Hóa đơn bán hàng Q2/2026
35	INV-2026Q3-006	36	15	26430000.00	PAID	BANK_TRANSFER	2026-03-22 07:00:00+00	2026-03-22 03:00:00+00	Hóa đơn bán hàng Q3/2026
4	INV-ORD-20261021-E0F69D	4	5	2616000.00	PAID	BANK_TRANSFER	2026-03-28 07:00:00+00	2026-03-28 03:00:00+00	\N
37	INV-ORD-20261126-Q4IP02	38	5	129980000.00	PAID	BANK_TRANSFER	2026-04-07 07:00:00+00	2026-04-07 03:00:00+00	\N
1	INV-ORD-20261018-B67852	1	5	6291000.00	PAID	COD	2026-04-24 07:00:00+00	2026-04-24 03:00:00+00	\N
31	INV-2026Q3-002	32	16	81540000.00	PAID	BANK_TRANSFER	2026-05-09 07:00:00+00	2026-05-09 03:00:00+00	Hóa đơn bán hàng Q3/2026
27	INV-2026Q2-004	28	17	48930000.00	PAID	COD	2026-05-18 07:00:00+00	2026-05-18 03:00:00+00	Hóa đơn bán hàng Q2/2026
23	INV-2026Q1-006	24	5	37520000.00	PAID	BANK_TRANSFER	2026-05-25 07:00:00+00	2026-05-25 03:00:00+00	Hóa đơn bán hàng Q1/2026
6	INV-ORD-20261022-025199	6	5	1992000.00	PAID	BANK_TRANSFER	2026-05-28 07:00:00+00	2026-05-28 03:00:00+00	\N
26	INV-2026Q2-003	27	16	62450000.00	PAID	COD	2026-06-05 07:00:00+00	2026-06-05 03:00:00+00	Hóa đơn bán hàng Q2/2026
41	INV-ORD-20261208-672043	42	5	57268000.00	PAID	COD	2026-06-14 07:00:00+00	2026-06-14 03:00:00+00	\N
22	INV-2026Q1-005	23	17	32950000.00	PAID	COD	2026-06-22 07:00:00+00	2026-06-22 03:00:00+00	Hóa đơn bán hàng Q1/2026
2	INV-ORD-20261018-805CC7	2	5	872000.00	PAID	COD	2026-06-27 07:00:00+00	2026-06-27 03:00:00+00	\N
25	INV-2026Q2-002	26	15	85470000.00	PAID	BANK_TRANSFER	2026-07-08 07:00:00+00	2026-07-08 03:00:00+00	Hóa đơn bán hàng Q2/2026
51	INV-ORD-20261211-EDD2F7	56	\N	39573600.00	PAID	BANK_TRANSFER	2026-07-17 07:00:00+00	2026-07-17 03:00:00+00	\N
12	INV-ORD-20261027-C4A975	12	5	21932000.00	PAID	COD	2026-07-25 07:00:00+00	2026-07-25 03:00:00+00	\N
14	INV-ORD-20261110-602444	14	5	45612000.00	PAID	COD	2026-08-15 07:00:00+00	2026-08-15 03:00:00+00	\N
39	INV-ORD-20261208-AD723E	40	5	5390000.00	PAID	COD	2026-08-28 07:00:00+00	2026-08-28 03:00:00+00	\N
19	INV-2026Q1-002	20	7	67170000.00	PAID	BANK_TRANSFER	2026-09-07 07:00:00+00	2026-09-07 03:00:00+00	Hóa đơn bán hàng Q1/2026
20	INV-2026Q1-003	21	15	28970000.00	PAID	COD	2026-09-16 07:00:00+00	2026-09-16 03:00:00+00	Hóa đơn bán hàng Q1/2026
58	INV-ORD-20261211-16365A	64	5	21790000.00	PAID	BANK_TRANSFER	2026-09-23 07:00:00+00	2026-09-23 03:00:00+00	\N
53	INV-ORD-20261211-630D3A	57	17	3423000.00	PAID	BANK_TRANSFER	2026-09-27 07:00:00+00	2026-09-27 03:00:00+00	\N
7	INV-ORD-20261022-D87A57	7	5	60980000.00	PAID	COD	2026-10-09 07:00:00+00	2026-10-09 03:00:00+00	\N
38	INV-ORD-20261128-Q4RB03	39	5	29980000.00	PAID	BANK_TRANSFER	2026-10-18 07:00:00+00	2026-10-18 03:00:00+00	\N
52	INV-ORD-20261119-AA3225	16	17	19990000.00	PAID	COD	2026-10-25 07:00:00+00	2026-10-25 03:00:00+00	\N
10	INV-ORD-20261023-9FE116	10	5	5121000.00	PAID	COD	2026-10-29 07:00:00+00	2026-10-29 03:00:00+00	\N
40	INV-ORD-20261208-E823EB	41	5	64890000.00	PAID	COD	2026-11-08 07:00:00+00	2026-11-08 03:00:00+00	\N
36	INV-ORD-20261124-Q4LG01	37	5	19470000.00	PAID	BANK_TRANSFER	2026-11-16 07:00:00+00	2026-11-16 03:00:00+00	\N
59	INV-ORD-20261211-DD6FE2	65	5	12680000.00	PAID	BANK_TRANSFER	2026-11-24 07:00:00+00	2026-11-24 03:00:00+00	\N
17	INV-ORD-20261130-8A3C13	17	1	3145000.00	PAID	COD	2026-11-28 07:00:00+00	2026-11-28 03:00:00+00	\N
50	INV-ORD-20261211-FD8FB1	55	5	5007200.00	PAID	COD	2026-12-08 07:00:00+00	2026-12-08 03:00:00+00	\N
60	INV-ORD-20261214-7937E7	66	5	67770000.00	PAID	COD	2026-12-12 07:00:00+00	2026-12-12 03:00:00+00	\N
28	INV-2026Q2-005	29	5	41730000.00	PAID	BANK_TRANSFER	2026-12-18 07:00:00+00	2026-12-18 03:00:00+00	Hóa đơn bán hàng Q2/2026
18	INV-2026Q1-001	19	5	29370000.00	PAID	BANK_TRANSFER	2026-01-18 07:00:00+00	2026-01-18 03:00:00+00	Hóa đơn bán hàng Q1/2026
34	INV-2026Q3-005	35	7	35210000.00	PAID	COD	2026-03-14 07:00:00+00	2026-03-14 03:00:00+00	Hóa đơn bán hàng Q3/2026
21	INV-2026Q1-004	22	16	46680000.00	PAID	COD	2026-04-15 07:00:00+00	2026-04-15 03:00:00+00	Hóa đơn bán hàng Q1/2026
61	INV-2025-H1	67	5	6291000.00	PAID	COD	2025-04-24 07:00:00+00	2025-04-24 03:00:00+00	\N
62	INV-2025-H5	68	5	7446000.00	PAID	COD	2025-02-27 07:00:00+00	2025-02-27 03:00:00+00	\N
63	INV-2025-H7	69	5	60980000.00	PAID	COD	2025-10-09 07:00:00+00	2025-10-09 03:00:00+00	\N
64	INV-2025-H10	70	5	5121000.00	PAID	COD	2025-10-29 07:00:00+00	2025-10-29 03:00:00+00	\N
65	INV-2025-H12	71	5	21932000.00	PAID	COD	2025-07-25 07:00:00+00	2025-07-25 03:00:00+00	\N
66	INV-2025-H13	72	5	2863200.00	PAID	COD	2025-01-25 07:00:00+00	2025-01-25 03:00:00+00	\N
67	INV-2025-H14	73	5	45612000.00	PAID	COD	2025-08-15 07:00:00+00	2025-08-15 03:00:00+00	\N
68	INV-2025-H16	74	17	19990000.00	PAID	COD	2025-10-25 07:00:00+00	2025-10-25 03:00:00+00	\N
69	INV-2025-H17	75	1	3145000.00	PAID	COD	2025-11-28 07:00:00+00	2025-11-28 03:00:00+00	\N
70	INV-2025-H19	76	5	29370000.00	PAID	BANK_TRANSFER	2025-01-18 07:00:00+00	2025-01-18 03:00:00+00	Hóa đơn bán hàng Q1/2026
71	INV-2025-H20	77	7	67170000.00	PAID	BANK_TRANSFER	2025-09-07 07:00:00+00	2025-09-07 03:00:00+00	Hóa đơn bán hàng Q1/2026
72	INV-2025-H21	78	15	28970000.00	PAID	COD	2025-09-16 07:00:00+00	2025-09-16 03:00:00+00	Hóa đơn bán hàng Q1/2026
73	INV-2025-H22	79	16	46680000.00	PAID	COD	2025-04-15 07:00:00+00	2025-04-15 03:00:00+00	Hóa đơn bán hàng Q1/2026
74	INV-2025-H23	80	17	32950000.00	PAID	COD	2025-06-22 07:00:00+00	2025-06-22 03:00:00+00	Hóa đơn bán hàng Q1/2026
75	INV-2025-H24	81	5	37520000.00	PAID	BANK_TRANSFER	2025-05-25 07:00:00+00	2025-05-25 03:00:00+00	Hóa đơn bán hàng Q1/2026
76	INV-2025-H25	82	7	75360000.00	PAID	BANK_TRANSFER	2025-03-06 07:00:00+00	2025-03-06 03:00:00+00	Hóa đơn bán hàng Q2/2026
77	INV-2025-H26	83	15	85470000.00	PAID	BANK_TRANSFER	2025-07-08 07:00:00+00	2025-07-08 03:00:00+00	Hóa đơn bán hàng Q2/2026
78	INV-2025-H27	84	16	62450000.00	PAID	COD	2025-06-05 07:00:00+00	2025-06-05 03:00:00+00	Hóa đơn bán hàng Q2/2026
79	INV-2025-H28	85	17	48930000.00	PAID	COD	2025-05-18 07:00:00+00	2025-05-18 03:00:00+00	Hóa đơn bán hàng Q2/2026
80	INV-2025-H29	86	5	41730000.00	PAID	BANK_TRANSFER	2025-12-18 07:00:00+00	2025-12-18 03:00:00+00	Hóa đơn bán hàng Q2/2026
81	INV-2025-H30	87	7	24170000.00	PAID	COD	2025-02-24 07:00:00+00	2025-02-24 03:00:00+00	Hóa đơn bán hàng Q2/2026
82	INV-2025-H31	88	15	160050000.00	PAID	BANK_TRANSFER	2025-01-12 07:00:00+00	2025-01-12 03:00:00+00	Hóa đơn bán hàng Q3/2026
83	INV-2025-H32	89	16	81540000.00	PAID	BANK_TRANSFER	2025-05-09 07:00:00+00	2025-05-09 03:00:00+00	Hóa đơn bán hàng Q3/2026
84	INV-2025-H33	90	17	86450000.00	PAID	COD	2025-02-08 07:00:00+00	2025-02-08 03:00:00+00	Hóa đơn bán hàng Q3/2026
85	INV-2025-H34	91	5	65940000.00	PAID	COD	2025-02-16 07:00:00+00	2025-02-16 03:00:00+00	Hóa đơn bán hàng Q3/2026
86	INV-2025-H35	92	7	35210000.00	PAID	COD	2025-03-14 07:00:00+00	2025-03-14 03:00:00+00	Hóa đơn bán hàng Q3/2026
87	INV-2025-H36	93	15	26430000.00	PAID	BANK_TRANSFER	2025-03-22 07:00:00+00	2025-03-22 03:00:00+00	Hóa đơn bán hàng Q3/2026
88	INV-2025-H37	94	5	19470000.00	PAID	BANK_TRANSFER	2025-11-16 07:00:00+00	2025-11-16 03:00:00+00	\N
89	INV-2025-H38	95	5	129980000.00	PAID	BANK_TRANSFER	2025-04-07 07:00:00+00	2025-04-07 03:00:00+00	\N
90	INV-2025-H39	96	5	29980000.00	PAID	BANK_TRANSFER	2025-10-18 07:00:00+00	2025-10-18 03:00:00+00	\N
91	INV-2025-H40	97	5	5390000.00	PAID	COD	2025-08-28 07:00:00+00	2025-08-28 03:00:00+00	\N
92	INV-2025-H41	98	5	64890000.00	PAID	COD	2025-11-08 07:00:00+00	2025-11-08 03:00:00+00	\N
93	INV-2025-H42	99	5	57268000.00	PAID	COD	2025-06-14 07:00:00+00	2025-06-14 03:00:00+00	\N
94	INV-2025-H55	100	5	5007200.00	PAID	COD	2025-12-08 07:00:00+00	2025-12-08 03:00:00+00	\N
95	INV-2025-H56	101	\N	39573600.00	PAID	BANK_TRANSFER	2025-07-17 07:00:00+00	2025-07-17 03:00:00+00	\N
96	INV-2025-H57	102	17	3423000.00	PAID	BANK_TRANSFER	2025-09-27 07:00:00+00	2025-09-27 03:00:00+00	\N
97	INV-2025-H64	103	5	21790000.00	PAID	BANK_TRANSFER	2025-09-23 07:00:00+00	2025-09-23 03:00:00+00	\N
98	INV-2025-H65	104	5	12680000.00	PAID	BANK_TRANSFER	2025-11-24 07:00:00+00	2025-11-24 03:00:00+00	\N
99	INV-2025-H66	105	5	67770000.00	PAID	COD	2025-12-12 07:00:00+00	2025-12-12 03:00:00+00	\N
100	INV-2024-H1	106	5	6291000.00	PAID	COD	2024-04-24 07:00:00+00	2024-04-24 03:00:00+00	\N
101	INV-2024-H5	107	5	7446000.00	PAID	COD	2024-02-27 07:00:00+00	2024-02-27 03:00:00+00	\N
102	INV-2024-H7	108	5	60980000.00	PAID	COD	2024-10-09 07:00:00+00	2024-10-09 03:00:00+00	\N
103	INV-2024-H12	109	5	21932000.00	PAID	COD	2024-07-25 07:00:00+00	2024-07-25 03:00:00+00	\N
104	INV-2024-H13	110	5	2863200.00	PAID	COD	2024-01-25 07:00:00+00	2024-01-25 03:00:00+00	\N
105	INV-2024-H14	111	5	45612000.00	PAID	COD	2024-08-15 07:00:00+00	2024-08-15 03:00:00+00	\N
106	INV-2024-H16	112	17	19990000.00	PAID	COD	2024-10-25 07:00:00+00	2024-10-25 03:00:00+00	\N
107	INV-2024-H19	113	5	29370000.00	PAID	BANK_TRANSFER	2024-01-18 07:00:00+00	2024-01-18 03:00:00+00	Hóa đơn bán hàng Q1/2026
108	INV-2024-H20	114	7	67170000.00	PAID	BANK_TRANSFER	2024-09-07 07:00:00+00	2024-09-07 03:00:00+00	Hóa đơn bán hàng Q1/2026
109	INV-2024-H21	115	15	28970000.00	PAID	COD	2024-09-16 07:00:00+00	2024-09-16 03:00:00+00	Hóa đơn bán hàng Q1/2026
110	INV-2024-H22	116	16	46680000.00	PAID	COD	2024-04-15 07:00:00+00	2024-04-15 03:00:00+00	Hóa đơn bán hàng Q1/2026
111	INV-2024-H23	117	17	32950000.00	PAID	COD	2024-06-22 07:00:00+00	2024-06-22 03:00:00+00	Hóa đơn bán hàng Q1/2026
112	INV-2024-H24	118	5	37520000.00	PAID	BANK_TRANSFER	2024-05-25 07:00:00+00	2024-05-25 03:00:00+00	Hóa đơn bán hàng Q1/2026
113	INV-2024-H25	119	7	75360000.00	PAID	BANK_TRANSFER	2024-03-06 07:00:00+00	2024-03-06 03:00:00+00	Hóa đơn bán hàng Q2/2026
114	INV-2024-H26	120	15	85470000.00	PAID	BANK_TRANSFER	2024-07-08 07:00:00+00	2024-07-08 03:00:00+00	Hóa đơn bán hàng Q2/2026
115	INV-2024-H27	121	16	62450000.00	PAID	COD	2024-06-05 07:00:00+00	2024-06-05 03:00:00+00	Hóa đơn bán hàng Q2/2026
116	INV-2024-H28	122	17	48930000.00	PAID	COD	2024-05-18 07:00:00+00	2024-05-18 03:00:00+00	Hóa đơn bán hàng Q2/2026
117	INV-2024-H29	123	5	41730000.00	PAID	BANK_TRANSFER	2024-12-18 07:00:00+00	2024-12-18 03:00:00+00	Hóa đơn bán hàng Q2/2026
118	INV-2024-H30	124	7	24170000.00	PAID	COD	2024-02-24 07:00:00+00	2024-02-24 03:00:00+00	Hóa đơn bán hàng Q2/2026
119	INV-2024-H31	125	15	160050000.00	PAID	BANK_TRANSFER	2024-01-12 07:00:00+00	2024-01-12 03:00:00+00	Hóa đơn bán hàng Q3/2026
120	INV-2024-H32	126	16	81540000.00	PAID	BANK_TRANSFER	2024-05-09 07:00:00+00	2024-05-09 03:00:00+00	Hóa đơn bán hàng Q3/2026
121	INV-2024-H33	127	17	86450000.00	PAID	COD	2024-02-08 07:00:00+00	2024-02-08 03:00:00+00	Hóa đơn bán hàng Q3/2026
122	INV-2024-H34	128	5	65940000.00	PAID	COD	2024-02-16 07:00:00+00	2024-02-16 03:00:00+00	Hóa đơn bán hàng Q3/2026
123	INV-2024-H35	129	7	35210000.00	PAID	COD	2024-03-14 07:00:00+00	2024-03-14 03:00:00+00	Hóa đơn bán hàng Q3/2026
124	INV-2024-H36	130	15	26430000.00	PAID	BANK_TRANSFER	2024-03-22 07:00:00+00	2024-03-22 03:00:00+00	Hóa đơn bán hàng Q3/2026
125	INV-2024-H37	131	5	19470000.00	PAID	BANK_TRANSFER	2024-11-16 07:00:00+00	2024-11-16 03:00:00+00	\N
126	INV-2024-H38	132	5	129980000.00	PAID	BANK_TRANSFER	2024-04-07 07:00:00+00	2024-04-07 03:00:00+00	\N
127	INV-2024-H39	133	5	29980000.00	PAID	BANK_TRANSFER	2024-10-18 07:00:00+00	2024-10-18 03:00:00+00	\N
128	INV-2024-H40	134	5	5390000.00	PAID	COD	2024-08-28 07:00:00+00	2024-08-28 03:00:00+00	\N
129	INV-2024-H41	135	5	64890000.00	PAID	COD	2024-11-08 07:00:00+00	2024-11-08 03:00:00+00	\N
130	INV-2024-H42	136	5	57268000.00	PAID	COD	2024-06-14 07:00:00+00	2024-06-14 03:00:00+00	\N
131	INV-2024-H55	137	5	5007200.00	PAID	COD	2024-12-08 07:00:00+00	2024-12-08 03:00:00+00	\N
132	INV-2024-H56	138	\N	39573600.00	PAID	BANK_TRANSFER	2024-07-17 07:00:00+00	2024-07-17 03:00:00+00	\N
133	INV-2024-H64	139	5	21790000.00	PAID	BANK_TRANSFER	2024-09-23 07:00:00+00	2024-09-23 03:00:00+00	\N
134	INV-2024-H65	140	5	12680000.00	PAID	BANK_TRANSFER	2024-11-24 07:00:00+00	2024-11-24 03:00:00+00	\N
135	INV-2024-H66	141	5	67770000.00	PAID	COD	2024-12-12 07:00:00+00	2024-12-12 03:00:00+00	\N
136	INV-2026-GAP-Q2	142	5	21980000.00	PAID	BANK_TRANSFER	2026-06-19 07:00:00+00	2026-06-19 03:00:00+00	Thanh toán tự động BANK_TRANSFER
137	INV-2026-GAP-Q3	143	5	19650000.00	PAID	BANK_TRANSFER	2026-08-19 07:00:00+00	2026-08-19 03:00:00+00	Thanh toán tự động BANK_TRANSFER
138	INV-2026-GAP-Q4	144	5	21930000.00	PAID	BANK_TRANSFER	2026-11-19 07:00:00+00	2026-11-19 03:00:00+00	Thanh toán tự động BANK_TRANSFER
139	INV-2025-GAP-Q2	145	5	21980000.00	PAID	BANK_TRANSFER	2025-06-19 07:00:00+00	2025-06-19 03:00:00+00	Thanh toán tự động BANK_TRANSFER
140	INV-2025-GAP-Q3	146	5	19650000.00	PAID	BANK_TRANSFER	2025-08-19 07:00:00+00	2025-08-19 03:00:00+00	Thanh toán tự động BANK_TRANSFER
141	INV-2025-GAP-Q4	147	5	21930000.00	PAID	BANK_TRANSFER	2025-11-19 07:00:00+00	2025-11-19 03:00:00+00	Thanh toán tự động BANK_TRANSFER
142	INV-2024-GAP-Q2	148	5	21980000.00	PAID	BANK_TRANSFER	2024-06-19 07:00:00+00	2024-06-19 03:00:00+00	Thanh toán tự động BANK_TRANSFER
143	INV-2024-GAP-Q3	149	5	19650000.00	PAID	BANK_TRANSFER	2024-08-19 07:00:00+00	2024-08-19 03:00:00+00	Thanh toán tự động BANK_TRANSFER
144	INV-2024-GAP-Q4	150	5	21930000.00	PAID	BANK_TRANSFER	2024-11-19 07:00:00+00	2024-11-19 03:00:00+00	Thanh toán tự động BANK_TRANSFER
145	INV-2024-M01-S1	151	5	37570000.00	PAID	BANK_TRANSFER	2024-01-21 07:00:00+00	2024-01-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
146	INV-2024-M01-S3	152	5	17980000.00	PAID	BANK_TRANSFER	2024-01-22 07:00:00+00	2024-01-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
147	INV-2024-M01-S8	153	5	8340000.00	PAID	BANK_TRANSFER	2024-01-23 07:00:00+00	2024-01-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
148	INV-2024-M02-S1	154	5	31480000.00	PAID	BANK_TRANSFER	2024-02-21 07:00:00+00	2024-02-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
149	INV-2024-M02-S3	155	5	3180000.00	PAID	BANK_TRANSFER	2024-02-22 07:00:00+00	2024-02-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
150	INV-2024-M02-S8	156	5	70680000.00	PAID	BANK_TRANSFER	2024-02-23 07:00:00+00	2024-02-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
151	INV-2024-M03-S1	157	5	23680000.00	PAID	BANK_TRANSFER	2024-03-21 07:00:00+00	2024-03-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
152	INV-2024-M03-S3	158	5	17980000.00	PAID	BANK_TRANSFER	2024-03-22 07:00:00+00	2024-03-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
153	INV-2024-M03-S8	159	5	79980000.00	PAID	BANK_TRANSFER	2024-03-23 07:00:00+00	2024-03-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
154	INV-2024-M04-S1	160	5	31770000.00	PAID	BANK_TRANSFER	2024-04-21 07:00:00+00	2024-04-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
155	INV-2024-M04-S3	161	5	28470000.00	PAID	BANK_TRANSFER	2024-04-22 07:00:00+00	2024-04-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
156	INV-2024-M04-S8	162	5	9670000.00	PAID	BANK_TRANSFER	2024-04-23 07:00:00+00	2024-04-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
157	INV-2024-M05-S1	163	5	32480000.00	PAID	BANK_TRANSFER	2024-05-21 07:00:00+00	2024-05-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
158	INV-2024-M05-S3	164	5	8080000.00	PAID	BANK_TRANSFER	2024-05-22 07:00:00+00	2024-05-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
159	INV-2024-M05-S8	165	5	66840000.00	PAID	BANK_TRANSFER	2024-05-23 07:00:00+00	2024-05-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
160	INV-2024-M06-S1	166	5	92170000.00	PAID	BANK_TRANSFER	2024-06-21 07:00:00+00	2024-06-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
161	INV-2024-M06-S3	167	5	12680000.00	PAID	BANK_TRANSFER	2024-06-22 07:00:00+00	2024-06-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
162	INV-2024-M06-S8	168	5	2940000.00	PAID	BANK_TRANSFER	2024-06-23 07:00:00+00	2024-06-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
163	INV-2024-M07-S1	169	5	31770000.00	PAID	BANK_TRANSFER	2024-07-21 07:00:00+00	2024-07-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
164	INV-2024-M07-S3	170	5	13830000.00	PAID	BANK_TRANSFER	2024-07-22 07:00:00+00	2024-07-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
165	INV-2024-M07-S8	171	5	8680000.00	PAID	BANK_TRANSFER	2024-07-23 07:00:00+00	2024-07-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
166	INV-2024-M08-S1	172	5	23680000.00	PAID	BANK_TRANSFER	2024-08-21 07:00:00+00	2024-08-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
167	INV-2024-M08-S3	173	5	8080000.00	PAID	BANK_TRANSFER	2024-08-22 07:00:00+00	2024-08-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
168	INV-2024-M08-S8	174	5	79980000.00	PAID	BANK_TRANSFER	2024-08-23 07:00:00+00	2024-08-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
169	INV-2024-M09-S1	175	5	26170000.00	PAID	BANK_TRANSFER	2024-09-21 07:00:00+00	2024-09-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
170	INV-2024-M09-S3	176	5	8530000.00	PAID	BANK_TRANSFER	2024-09-22 07:00:00+00	2024-09-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
171	INV-2024-M09-S8	177	5	21480000.00	PAID	BANK_TRANSFER	2024-09-23 07:00:00+00	2024-09-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
172	INV-2024-M10-S1	178	5	78760000.00	PAID	BANK_TRANSFER	2024-10-21 07:00:00+00	2024-10-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
173	INV-2024-M10-S3	179	5	15330000.00	PAID	BANK_TRANSFER	2024-10-22 07:00:00+00	2024-10-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
174	INV-2024-M10-S8	180	5	9670000.00	PAID	BANK_TRANSFER	2024-10-23 07:00:00+00	2024-10-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
175	INV-2024-M11-S1	181	5	50970000.00	PAID	BANK_TRANSFER	2024-11-21 07:00:00+00	2024-11-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
176	INV-2024-M11-S3	182	5	23680000.00	PAID	BANK_TRANSFER	2024-11-22 07:00:00+00	2024-11-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
177	INV-2024-M11-S8	183	5	7540000.00	PAID	BANK_TRANSFER	2024-11-23 07:00:00+00	2024-11-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
178	INV-2024-M12-S1	184	5	38970000.00	PAID	BANK_TRANSFER	2024-12-21 07:00:00+00	2024-12-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
179	INV-2024-M12-S3	185	5	14470000.00	PAID	BANK_TRANSFER	2024-12-22 07:00:00+00	2024-12-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
180	INV-2024-M12-S8	186	5	67930000.00	PAID	BANK_TRANSFER	2024-12-23 07:00:00+00	2024-12-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
181	INV-2025-M01-S1	187	5	37570000.00	PAID	BANK_TRANSFER	2025-01-21 07:00:00+00	2025-01-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
182	INV-2025-M01-S3	188	5	17980000.00	PAID	BANK_TRANSFER	2025-01-22 07:00:00+00	2025-01-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
183	INV-2025-M01-S8	189	5	8340000.00	PAID	BANK_TRANSFER	2025-01-23 07:00:00+00	2025-01-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
184	INV-2025-M02-S1	190	5	31480000.00	PAID	BANK_TRANSFER	2025-02-21 07:00:00+00	2025-02-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
185	INV-2025-M02-S3	191	5	3180000.00	PAID	BANK_TRANSFER	2025-02-22 07:00:00+00	2025-02-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
186	INV-2025-M02-S8	192	5	70680000.00	PAID	BANK_TRANSFER	2025-02-23 07:00:00+00	2025-02-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
187	INV-2025-M03-S1	193	5	23680000.00	PAID	BANK_TRANSFER	2025-03-21 07:00:00+00	2025-03-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
188	INV-2025-M03-S3	194	5	17980000.00	PAID	BANK_TRANSFER	2025-03-22 07:00:00+00	2025-03-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
189	INV-2025-M03-S8	195	5	79980000.00	PAID	BANK_TRANSFER	2025-03-23 07:00:00+00	2025-03-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
190	INV-2025-M04-S1	196	5	31770000.00	PAID	BANK_TRANSFER	2025-04-21 07:00:00+00	2025-04-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
191	INV-2025-M04-S3	197	5	28470000.00	PAID	BANK_TRANSFER	2025-04-22 07:00:00+00	2025-04-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
192	INV-2025-M04-S8	198	5	9670000.00	PAID	BANK_TRANSFER	2025-04-23 07:00:00+00	2025-04-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
193	INV-2025-M05-S1	199	5	32480000.00	PAID	BANK_TRANSFER	2025-05-21 07:00:00+00	2025-05-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
194	INV-2025-M05-S3	200	5	8080000.00	PAID	BANK_TRANSFER	2025-05-22 07:00:00+00	2025-05-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
195	INV-2025-M05-S8	201	5	66840000.00	PAID	BANK_TRANSFER	2025-05-23 07:00:00+00	2025-05-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
196	INV-2025-M06-S1	202	5	92170000.00	PAID	BANK_TRANSFER	2025-06-21 07:00:00+00	2025-06-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
197	INV-2025-M06-S3	203	5	12680000.00	PAID	BANK_TRANSFER	2025-06-22 07:00:00+00	2025-06-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
198	INV-2025-M06-S8	204	5	2940000.00	PAID	BANK_TRANSFER	2025-06-23 07:00:00+00	2025-06-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
199	INV-2025-M07-S1	205	5	31770000.00	PAID	BANK_TRANSFER	2025-07-21 07:00:00+00	2025-07-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
200	INV-2025-M07-S3	206	5	13830000.00	PAID	BANK_TRANSFER	2025-07-22 07:00:00+00	2025-07-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
201	INV-2025-M07-S8	207	5	8680000.00	PAID	BANK_TRANSFER	2025-07-23 07:00:00+00	2025-07-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
202	INV-2025-M08-S1	208	5	23680000.00	PAID	BANK_TRANSFER	2025-08-21 07:00:00+00	2025-08-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
203	INV-2025-M08-S3	209	5	8080000.00	PAID	BANK_TRANSFER	2025-08-22 07:00:00+00	2025-08-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
204	INV-2025-M08-S8	210	5	79980000.00	PAID	BANK_TRANSFER	2025-08-23 07:00:00+00	2025-08-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
205	INV-2025-M09-S1	211	5	28170000.00	PAID	BANK_TRANSFER	2025-09-21 07:00:00+00	2025-09-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
206	INV-2025-M09-S3	212	5	8340000.00	PAID	BANK_TRANSFER	2025-09-22 07:00:00+00	2025-09-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
207	INV-2025-M09-S8	213	5	17480000.00	PAID	BANK_TRANSFER	2025-09-23 07:00:00+00	2025-09-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
208	INV-2025-M10-S1	214	5	20470000.00	PAID	BANK_TRANSFER	2025-10-21 07:00:00+00	2025-10-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
209	INV-2025-M10-S3	215	5	9330000.00	PAID	BANK_TRANSFER	2025-10-22 07:00:00+00	2025-10-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
210	INV-2025-M10-S8	216	5	68270000.00	PAID	BANK_TRANSFER	2025-10-23 07:00:00+00	2025-10-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
211	INV-2025-M11-S1	217	5	27180000.00	PAID	BANK_TRANSFER	2025-11-21 07:00:00+00	2025-11-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
212	INV-2025-M11-S3	218	5	27180000.00	PAID	BANK_TRANSFER	2025-11-22 07:00:00+00	2025-11-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
213	INV-2025-M11-S8	219	5	25980000.00	PAID	BANK_TRANSFER	2025-11-23 07:00:00+00	2025-11-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
214	INV-2025-M12-S1	220	5	38970000.00	PAID	BANK_TRANSFER	2025-12-21 07:00:00+00	2025-12-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
215	INV-2025-M12-S3	221	5	14470000.00	PAID	BANK_TRANSFER	2025-12-22 07:00:00+00	2025-12-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
216	INV-2025-M12-S8	222	5	67930000.00	PAID	BANK_TRANSFER	2025-12-23 07:00:00+00	2025-12-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
217	INV-2026-M01-S1	223	5	37570000.00	PAID	BANK_TRANSFER	2026-01-21 07:00:00+00	2026-01-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
218	INV-2026-M01-S3	224	5	17980000.00	PAID	BANK_TRANSFER	2026-01-22 07:00:00+00	2026-01-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
219	INV-2026-M01-S8	225	5	8340000.00	PAID	BANK_TRANSFER	2026-01-23 07:00:00+00	2026-01-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
220	INV-2026-M02-S1	226	5	31480000.00	PAID	BANK_TRANSFER	2026-02-21 07:00:00+00	2026-02-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
221	INV-2026-M02-S3	227	5	3180000.00	PAID	BANK_TRANSFER	2026-02-22 07:00:00+00	2026-02-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
222	INV-2026-M02-S8	228	5	70680000.00	PAID	BANK_TRANSFER	2026-02-23 07:00:00+00	2026-02-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
223	INV-2026-M03-S1	229	5	23680000.00	PAID	BANK_TRANSFER	2026-03-21 07:00:00+00	2026-03-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
224	INV-2026-M03-S3	230	5	17980000.00	PAID	BANK_TRANSFER	2026-03-22 07:00:00+00	2026-03-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
225	INV-2026-M03-S8	231	5	79980000.00	PAID	BANK_TRANSFER	2026-03-23 07:00:00+00	2026-03-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
226	INV-2026-M04-S1	232	5	31770000.00	PAID	BANK_TRANSFER	2026-04-21 07:00:00+00	2026-04-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
227	INV-2026-M04-S3	233	5	28470000.00	PAID	BANK_TRANSFER	2026-04-22 07:00:00+00	2026-04-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
228	INV-2026-M04-S8	234	5	9670000.00	PAID	BANK_TRANSFER	2026-04-23 07:00:00+00	2026-04-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
229	INV-2026-M05-S1	235	5	32480000.00	PAID	BANK_TRANSFER	2026-05-21 07:00:00+00	2026-05-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
230	INV-2026-M05-S3	236	5	8080000.00	PAID	BANK_TRANSFER	2026-05-22 07:00:00+00	2026-05-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
231	INV-2026-M05-S8	237	5	66840000.00	PAID	BANK_TRANSFER	2026-05-23 07:00:00+00	2026-05-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
232	INV-2026-M06-S1	238	5	27180000.00	PAID	BANK_TRANSFER	2026-06-21 07:00:00+00	2026-06-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
233	INV-2026-M06-S3	239	5	12680000.00	PAID	BANK_TRANSFER	2026-06-22 07:00:00+00	2026-06-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
234	INV-2026-M06-S8	240	5	66840000.00	PAID	BANK_TRANSFER	2026-06-23 07:00:00+00	2026-06-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
235	INV-2026-M07-S1	241	5	31770000.00	PAID	BANK_TRANSFER	2026-07-21 07:00:00+00	2026-07-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
236	INV-2026-M07-S3	242	5	13830000.00	PAID	BANK_TRANSFER	2026-07-22 07:00:00+00	2026-07-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
237	INV-2026-M07-S8	243	5	8680000.00	PAID	BANK_TRANSFER	2026-07-23 07:00:00+00	2026-07-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
238	INV-2026-M08-S1	244	5	23680000.00	PAID	BANK_TRANSFER	2026-08-21 07:00:00+00	2026-08-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
239	INV-2026-M08-S3	245	5	8080000.00	PAID	BANK_TRANSFER	2026-08-22 07:00:00+00	2026-08-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
240	INV-2026-M08-S8	246	5	79980000.00	PAID	BANK_TRANSFER	2026-08-23 07:00:00+00	2026-08-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
241	INV-2026-M09-S1	247	5	28170000.00	PAID	BANK_TRANSFER	2026-09-21 07:00:00+00	2026-09-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
242	INV-2026-M09-S3	248	5	8340000.00	PAID	BANK_TRANSFER	2026-09-22 07:00:00+00	2026-09-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
243	INV-2026-M09-S8	249	5	17480000.00	PAID	BANK_TRANSFER	2026-09-23 07:00:00+00	2026-09-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
244	INV-2026-M10-S1	250	5	20470000.00	PAID	BANK_TRANSFER	2026-10-21 07:00:00+00	2026-10-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
245	INV-2026-M10-S3	251	5	9330000.00	PAID	BANK_TRANSFER	2026-10-22 07:00:00+00	2026-10-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
246	INV-2026-M10-S8	252	5	68270000.00	PAID	BANK_TRANSFER	2026-10-23 07:00:00+00	2026-10-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
247	INV-2026-M11-S1	253	5	27180000.00	PAID	BANK_TRANSFER	2026-11-21 07:00:00+00	2026-11-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
248	INV-2026-M11-S3	254	5	27180000.00	PAID	BANK_TRANSFER	2026-11-22 07:00:00+00	2026-11-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
249	INV-2026-M11-S8	255	5	25980000.00	PAID	BANK_TRANSFER	2026-11-23 07:00:00+00	2026-11-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
250	INV-2026-M12-S1	256	5	38970000.00	PAID	BANK_TRANSFER	2026-12-21 07:00:00+00	2026-12-21 03:00:00+00	Thanh toán tự động BANK_TRANSFER
251	INV-2026-M12-S3	257	5	14470000.00	PAID	BANK_TRANSFER	2026-12-22 07:00:00+00	2026-12-22 03:00:00+00	Thanh toán tự động BANK_TRANSFER
252	INV-2026-M12-S8	258	5	67930000.00	PAID	BANK_TRANSFER	2026-12-23 07:00:00+00	2026-12-23 03:00:00+00	Thanh toán tự động BANK_TRANSFER
\.


--
-- Data for Name: order_items; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.order_items (order_item_id, order_id, variant_id, product_name, variant_name, image_url, original_price, unit_price, promotion_id, promotion_name, promotion_discount, quantity, total_price, is_reviewed, cost_price) FROM stdin;
65	40	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
66	41	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-512gb.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	48740000
115	80	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	\N	14990000.00	14990000.00	\N	\N	0.00	2	29980000.00	t	11200000
116	80	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	\N	990000.00	990000.00	\N	\N	0.00	3	2970000.00	f	700000
1	1	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/s/o/sony-wh-1000xm5.png	6990000.00	6291000.00	1	Lễ Hội Âm Thanh Đỉnh Cao - Giảm 10%	699000.00	1	6291000.00	f	5240000
117	81	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	\N	5690000.00	5690000.00	\N	\N	0.00	3	17070000.00	t	4250000
118	81	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	\N	2490000.00	2490000.00	\N	\N	0.00	3	7470000.00	f	1800000
119	81	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	\N	6490000.00	6490000.00	\N	\N	0.00	2	12980000.00	t	4850000
120	82	2	Laptop ASUS Zenbook 14 OLED UX3405	Bạc Foggy Silver - Ultra 7 - 32GB / 1TB	\N	31990000.00	31990000.00	\N	\N	0.00	2	63980000.00	t	24000000
121	82	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	\N	5690000.00	5690000.00	\N	\N	0.00	2	11380000.00	t	4250000
122	83	21	iPhone Dou	Trời đêm - 512GB	\N	71490000.00	71490000.00	\N	\N	0.00	1	71490000.00	t	54000000
123	83	5	Tai nghe chụp tai Sony WH-1000XM5	Bạc Ánh Kim Platinum Silver	\N	6990000.00	6990000.00	\N	\N	0.00	2	13980000.00	t	5200000
124	84	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	\N	21490000.00	21490000.00	\N	\N	0.00	2	42980000.00	t	16200000
125	84	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	\N	6490000.00	6490000.00	\N	\N	0.00	3	19470000.00	t	4850000
126	85	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	\N	14990000.00	14990000.00	\N	\N	0.00	3	44970000.00	t	11200000
127	85	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	\N	990000.00	990000.00	\N	\N	0.00	4	3960000.00	f	700000
128	86	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	\N	10990000.00	10990000.00	\N	\N	0.00	3	32970000.00	t	8200000
129	86	10	Chuột công thái học không dây Logitech MX Master 3S	Đen Graphite	\N	2190000.00	2190000.00	\N	\N	0.00	4	8760000.00	t	1600000
130	87	7	Bàn phím cơ không dây FL-Esports GP75	Taro Purple - Kailh Box Jellyfish	\N	2190000.00	2190000.00	\N	\N	0.00	4	8760000.00	t	1550000
131	87	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	\N	2490000.00	2490000.00	\N	\N	0.00	4	9960000.00	t	1800000
132	87	15	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Bạc Titanium Silver	\N	1090000.00	1090000.00	\N	\N	0.00	5	5450000.00	f	780000
133	88	21	iPhone Dou	Trời đêm - 512GB	\N	71490000.00	71490000.00	\N	\N	0.00	2	142980000.00	t	54000000
134	88	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	\N	5690000.00	5690000.00	\N	\N	0.00	3	17070000.00	t	4250000
135	89	1	Laptop ASUS Zenbook 14 OLED UX3405	Xanh Ponder Blue - Ultra 5 - 16GB / 512GB	\N	24990000.00	24990000.00	\N	\N	0.00	3	74970000.00	t	18700000
136	89	9	Chuột công thái học không dây Logitech MX Master 3S	Xám Nhạt Pale Grey	\N	2190000.00	2190000.00	\N	\N	0.00	3	6570000.00	t	1600000
137	90	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	\N	21490000.00	21490000.00	\N	\N	0.00	3	64470000.00	t	16200000
138	90	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	\N	10990000.00	10990000.00	\N	\N	0.00	2	21980000.00	t	8200000
139	91	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	\N	14990000.00	14990000.00	\N	\N	0.00	3	44970000.00	t	11200000
140	91	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	\N	6990000.00	6990000.00	\N	\N	0.00	3	20970000.00	t	5200000
141	92	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	\N	6490000.00	6490000.00	\N	\N	0.00	4	25960000.00	t	4850000
142	92	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar White	\N	1850000.00	1850000.00	\N	\N	0.00	5	9250000.00	t	1200000
143	93	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	\N	2490000.00	2490000.00	\N	\N	0.00	6	14940000.00	t	1800000
144	93	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen Nhám Stealth Black	\N	1090000.00	1090000.00	\N	\N	0.00	6	6540000.00	f	780000
145	93	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	\N	990000.00	990000.00	\N	\N	0.00	5	4950000.00	f	700000
146	94	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/l/g/lg-ultragear-27gr75q.png	6490000.00	6490000.00	\N	\N	0.00	3	19470000.00	f	4870000
147	95	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-512gb.jpg	64990000.00	64990000.00	\N	\N	0.00	2	129980000.00	f	48740000
148	96	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	https://cdn2.cellphones.com.vn/insecure/rs:fill:300:300/q:100/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-18-pro-max-01.jpg	14990000.00	14990000.00	\N	\N	0.00	2	29980000.00	f	11240000
149	97	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
150	98	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-512gb.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	48740000
151	99	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/g/r/group_561_10__6.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	29	57768000.00	f	1870000
21	17	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar White	https://cdn2.cellphones.com.vn/insecure/rs:fill:300:300/q:100/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-18-pro-max-01.jpg	1850000.00	1572500.00	3	Combo Phụ Kiện Lập Trình & Gear - Giảm 15%	277500.00	2	3145000.00	f	1200000
23	19	1	Laptop ASUS Zenbook 14 OLED UX3405	Xanh Ponder Blue - Ultra 5 - 16GB / 512GB	\N	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	t	18700000
24	19	9	Chuột công thái học không dây Logitech MX Master 3S	Xám Nhạt Pale Grey	\N	2190000.00	2190000.00	\N	\N	0.00	2	4380000.00	t	1600000
25	20	19	iPhone Dou	Trời đêm - 256GB	\N	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	t	49500000
26	20	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen Nhám Stealth Black	\N	1090000.00	1090000.00	\N	\N	0.00	2	2180000.00	f	780000
27	21	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	\N	10990000.00	10990000.00	\N	\N	0.00	2	21980000.00	t	8200000
28	21	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	\N	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	t	5200000
29	22	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	\N	21490000.00	21490000.00	\N	\N	0.00	2	42980000.00	t	16200000
30	22	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar White	\N	1850000.00	1850000.00	\N	\N	0.00	2	3700000.00	f	1200000
31	23	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	\N	14990000.00	14990000.00	\N	\N	0.00	2	29980000.00	t	11200000
32	23	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	\N	990000.00	990000.00	\N	\N	0.00	3	2970000.00	f	700000
33	24	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	\N	5690000.00	5690000.00	\N	\N	0.00	3	17070000.00	t	4250000
34	24	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	\N	2490000.00	2490000.00	\N	\N	0.00	3	7470000.00	f	1800000
35	24	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	\N	6490000.00	6490000.00	\N	\N	0.00	2	12980000.00	t	4850000
36	25	2	Laptop ASUS Zenbook 14 OLED UX3405	Bạc Foggy Silver - Ultra 7 - 32GB / 1TB	\N	31990000.00	31990000.00	\N	\N	0.00	2	63980000.00	t	24000000
37	25	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	\N	5690000.00	5690000.00	\N	\N	0.00	2	11380000.00	t	4250000
38	26	21	iPhone Dou	Trời đêm - 512GB	\N	71490000.00	71490000.00	\N	\N	0.00	1	71490000.00	t	54000000
39	26	5	Tai nghe chụp tai Sony WH-1000XM5	Bạc Ánh Kim Platinum Silver	\N	6990000.00	6990000.00	\N	\N	0.00	2	13980000.00	t	5200000
40	27	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	\N	21490000.00	21490000.00	\N	\N	0.00	2	42980000.00	t	16200000
41	27	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	\N	6490000.00	6490000.00	\N	\N	0.00	3	19470000.00	t	4850000
42	28	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	\N	14990000.00	14990000.00	\N	\N	0.00	3	44970000.00	t	11200000
43	28	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	\N	990000.00	990000.00	\N	\N	0.00	4	3960000.00	f	700000
44	29	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	\N	10990000.00	10990000.00	\N	\N	0.00	3	32970000.00	t	8200000
45	29	10	Chuột công thái học không dây Logitech MX Master 3S	Đen Graphite	\N	2190000.00	2190000.00	\N	\N	0.00	4	8760000.00	t	1600000
46	30	7	Bàn phím cơ không dây FL-Esports GP75	Taro Purple - Kailh Box Jellyfish	\N	2190000.00	2190000.00	\N	\N	0.00	4	8760000.00	t	1550000
47	30	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	\N	2490000.00	2490000.00	\N	\N	0.00	4	9960000.00	t	1800000
48	30	15	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Bạc Titanium Silver	\N	1090000.00	1090000.00	\N	\N	0.00	5	5450000.00	f	780000
49	31	21	iPhone Dou	Trời đêm - 512GB	\N	71490000.00	71490000.00	\N	\N	0.00	2	142980000.00	t	54000000
50	31	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	\N	5690000.00	5690000.00	\N	\N	0.00	3	17070000.00	t	4250000
51	32	1	Laptop ASUS Zenbook 14 OLED UX3405	Xanh Ponder Blue - Ultra 5 - 16GB / 512GB	\N	24990000.00	24990000.00	\N	\N	0.00	3	74970000.00	t	18700000
52	32	9	Chuột công thái học không dây Logitech MX Master 3S	Xám Nhạt Pale Grey	\N	2190000.00	2190000.00	\N	\N	0.00	3	6570000.00	t	1600000
53	33	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	\N	21490000.00	21490000.00	\N	\N	0.00	3	64470000.00	t	16200000
54	33	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	\N	10990000.00	10990000.00	\N	\N	0.00	2	21980000.00	t	8200000
55	34	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	\N	14990000.00	14990000.00	\N	\N	0.00	3	44970000.00	t	11200000
56	34	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	\N	6990000.00	6990000.00	\N	\N	0.00	3	20970000.00	t	5200000
57	35	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	\N	6490000.00	6490000.00	\N	\N	0.00	4	25960000.00	t	4850000
58	35	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar White	\N	1850000.00	1850000.00	\N	\N	0.00	5	9250000.00	t	1200000
59	36	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	\N	2490000.00	2490000.00	\N	\N	0.00	6	14940000.00	t	1800000
60	36	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen Nhám Stealth Black	\N	1090000.00	1090000.00	\N	\N	0.00	6	6540000.00	f	780000
61	36	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	\N	990000.00	990000.00	\N	\N	0.00	5	4950000.00	f	700000
62	37	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/l/g/lg-ultragear-27gr75q.png	6490000.00	6490000.00	\N	\N	0.00	3	19470000.00	f	4870000
63	38	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-512gb.jpg	64990000.00	64990000.00	\N	\N	0.00	2	129980000.00	f	48740000
107	76	1	Laptop ASUS Zenbook 14 OLED UX3405	Xanh Ponder Blue - Ultra 5 - 16GB / 512GB	\N	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	t	18700000
108	76	9	Chuột công thái học không dây Logitech MX Master 3S	Xám Nhạt Pale Grey	\N	2190000.00	2190000.00	\N	\N	0.00	2	4380000.00	t	1600000
109	77	19	iPhone Dou	Trời đêm - 256GB	\N	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	t	49500000
110	77	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen Nhám Stealth Black	\N	1090000.00	1090000.00	\N	\N	0.00	2	2180000.00	f	780000
111	78	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	\N	10990000.00	10990000.00	\N	\N	0.00	2	21980000.00	t	8200000
112	78	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	\N	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	t	5200000
113	79	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	\N	21490000.00	21490000.00	\N	\N	0.00	2	42980000.00	t	16200000
9	9	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White (Cảm biến điều chỉnh ánh sáng thông minh)	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/d/e/den-ban-yeelight-smart.png	990000.00	871200.00	6	Đổi Mới Không Gian Sống SmartHome - Giảm 12%	118800.00	1	871200.00	f	740000
5	5	7	Bàn phím cơ không dây FL-Esports GP75	Taro Purple / Switch Kailh Box Jellyfish / 3 Mode	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/b/a/ban-phim-co-fl-esports-gp75-taro.png	2190000.00	1861500.00	3	Combo Phụ Kiện Lập Trình & Gear - Giảm 15%	328500.00	4	7446000.00	f	1640000
3	3	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	Đen Viền Bạc Màn Hình LCD 140W Công Suất Cao	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/p/i/pin-anker-737-24000mah.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	2	3984000.00	f	1870000
4	4	15	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Bạc Titanium Silver (2x Type-C + 1x USB-A 67W)	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/s/a/sac-anker-prime-67w-silver.png	1090000.00	872000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	218000.00	3	2616000.00	f	820000
6	6	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	Đen Viền Bạc Màn Hình LCD 140W Công Suất Cao	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/p/i/pin-anker-737-24000mah.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	1	1992000.00	t	1870000
2	2	15	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Bạc Titanium Silver (2x Type-C + 1x USB-A 67W)	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/s/a/sac-anker-prime-67w-silver.png	1090000.00	872000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	218000.00	1	872000.00	f	820000
8	8	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD 120Hz IPS Black / USB-C Hub 90W	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-dell-ultrasharp-u2724d.png	10990000.00	10190000.00	4	Tuần Lễ Màn Hình Đồ Họa & Gaming - Giảm 800.000đ	800000.00	1	10190000.00	f	8240000
11	11	9	Chuột công thái học không dây Logitech MX Master 3S	Xám Nhạt Pale Grey (Silent Click / 8000 DPI)	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/m/x/mx-master-3s-grey.png	2190000.00	1861500.00	3	Combo Phụ Kiện Lập Trình & Gear - Giảm 15%	328500.00	1	1861500.00	f	1640000
64	39	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	https://cdn2.cellphones.com.vn/insecure/rs:fill:300:300/q:100/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-18-pro-max-01.jpg	14990000.00	14990000.00	\N	\N	0.00	2	29980000.00	f	11240000
14	13	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	Đen Viền Bạc Màn Hình LCD 140W Công Suất Cao	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/p/i/pin-anker-737-24000mah.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	1	1992000.00	f	1870000
15	13	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White (Cảm biến điều chỉnh ánh sáng thông minh)	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/d/e/den-ban-yeelight-smart.png	990000.00	871200.00	6	Đổi Mới Không Gian Sống SmartHome - Giảm 12%	118800.00	1	871200.00	t	740000
12	12	3	Laptop Gaming Acer Nitro V 15	Core i5-13420H / RTX 4050 6GB / 16GB / 512GB / Đen Obsidian	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/c/acer-nitro-5.png	21490000.00	19990000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	1	19990000.00	f	16120000
13	12	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	Đen Viền Bạc Màn Hình LCD 140W Công Suất Cao	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/p/i/pin-anker-737-24000mah.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	1	1992000.00	f	1870000
10	10	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5121000.00	1	Lễ Hội Âm Thanh Đỉnh Cao - Giảm 10%	569000.00	1	5121000.00	t	4270000
19	15	5	Tai nghe chụp tai Sony WH-1000XM5	Bạc Ánh Kim Platinum Silver	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/s/o/sony-wh-1000xm5-silver.png	6990000.00	6291000.00	1	Lễ Hội Âm Thanh Đỉnh Cao - Giảm 10%	699000.00	1	6291000.00	t	5240000
20	16	3	Laptop Gaming Acer Nitro V 15	Đen Obsidian - i5-13420H - 16GB / 512GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/c/acer-nitro-5.png	21490000.00	19990000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	1	19990000.00	t	16120000
16	14	1	Laptop ASUS Zenbook 14 OLED UX3405	Intel Core Ultra 5 / 16GB RAM / 512GB SSD / Xanh Ponder Blue	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	24990000.00	23490000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	1	23490000.00	f	18740000
17	14	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD 120Hz IPS Black / USB-C Hub 90W	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-dell-ultrasharp-u2724d.png	10990000.00	10190000.00	4	Tuần Lễ Màn Hình Đồ Họa & Gaming - Giảm 800.000đ	800000.00	2	20380000.00	f	8240000
18	14	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	Đen Viền Bạc Màn Hình LCD 140W Công Suất Cao	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/p/i/pin-anker-737-24000mah.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	1	1992000.00	f	1870000
114	79	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar White	\N	1850000.00	1850000.00	\N	\N	0.00	2	3700000.00	f	1200000
67	42	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/g/r/group_561_10__6.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	29	57768000.00	f	1870000
80	55	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5007200.00	6	Đổi Mới Không Gian Sống SmartHome - Giảm 12%	682800.00	1	5007200.00	f	4270000
81	56	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	https://cdn2.cellphones.com.vn/insecure/rs:fill:300:300/q:100/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-18-pro-max-01.jpg	14990000.00	13191200.00	6	Đổi Mới Không Gian Sống SmartHome - Giảm 12%	1798800.00	3	39573600.00	f	11240000
82	57	10	Chuột công thái học không dây Logitech MX Master 3S	Đen Graphite	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/m/x/mx-master-3s.png	2190000.00	1861500.00	3	Combo Phụ Kiện Lập Trình & Gear - Giảm 15%	328500.00	2	3723000.00	f	1640000
91	64	1	Laptop ASUS Zenbook 14 OLED UX3405	Xanh Ponder Blue - Ultra 5 - 16GB / 512GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	24990000.00	23490000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	1	23490000.00	f	18740000
92	65	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen Nhám Stealth Black	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/c/u/cu-sac-anker-nano-45w-a121d-ip18_2__1.png	1090000.00	872000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	218000.00	15	13080000.00	f	820000
93	66	1	Laptop ASUS Zenbook 14 OLED UX3405	Xanh Ponder Blue - Ultra 5 - 16GB / 512GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	24990000.00	22990000.00	7	Mùa Tựu Trường Back to School - Giảm 2.000.000đ Laptop	2000000.00	3	68970000.00	f	18740000
7	7	2	Laptop ASUS Zenbook 14 OLED UX3405	Intel Core Ultra 7 / 32GB RAM / 1TB SSD / Bạc Foggy Silver	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	31990000.00	30490000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	2	60980000.00	f	23990000
94	67	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/s/o/sony-wh-1000xm5.png	6990000.00	6291000.00	1	Lễ Hội Âm Thanh Đỉnh Cao - Giảm 10%	699000.00	1	6291000.00	f	5240000
95	68	7	Bàn phím cơ không dây FL-Esports GP75	Taro Purple / Switch Kailh Box Jellyfish / 3 Mode	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/b/a/ban-phim-co-fl-esports-gp75-taro.png	2190000.00	1861500.00	3	Combo Phụ Kiện Lập Trình & Gear - Giảm 15%	328500.00	4	7446000.00	f	1640000
96	69	2	Laptop ASUS Zenbook 14 OLED UX3405	Intel Core Ultra 7 / 32GB RAM / 1TB SSD / Bạc Foggy Silver	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	31990000.00	30490000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	2	60980000.00	f	23990000
97	70	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5121000.00	1	Lễ Hội Âm Thanh Đỉnh Cao - Giảm 10%	569000.00	1	5121000.00	t	4270000
98	71	3	Laptop Gaming Acer Nitro V 15	Core i5-13420H / RTX 4050 6GB / 16GB / 512GB / Đen Obsidian	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/c/acer-nitro-5.png	21490000.00	19990000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	1	19990000.00	f	16120000
99	71	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	Đen Viền Bạc Màn Hình LCD 140W Công Suất Cao	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/p/i/pin-anker-737-24000mah.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	1	1992000.00	f	1870000
100	72	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	Đen Viền Bạc Màn Hình LCD 140W Công Suất Cao	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/p/i/pin-anker-737-24000mah.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	1	1992000.00	f	1870000
101	72	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White (Cảm biến điều chỉnh ánh sáng thông minh)	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/d/e/den-ban-yeelight-smart.png	990000.00	871200.00	6	Đổi Mới Không Gian Sống SmartHome - Giảm 12%	118800.00	1	871200.00	t	740000
102	73	1	Laptop ASUS Zenbook 14 OLED UX3405	Intel Core Ultra 5 / 16GB RAM / 512GB SSD / Xanh Ponder Blue	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	24990000.00	23490000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	1	23490000.00	f	18740000
103	73	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD 120Hz IPS Black / USB-C Hub 90W	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-dell-ultrasharp-u2724d.png	10990000.00	10190000.00	4	Tuần Lễ Màn Hình Đồ Họa & Gaming - Giảm 800.000đ	800000.00	2	20380000.00	f	8240000
104	73	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	Đen Viền Bạc Màn Hình LCD 140W Công Suất Cao	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/p/i/pin-anker-737-24000mah.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	1	1992000.00	f	1870000
105	74	3	Laptop Gaming Acer Nitro V 15	Đen Obsidian - i5-13420H - 16GB / 512GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/c/acer-nitro-5.png	21490000.00	19990000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	1	19990000.00	t	16120000
106	75	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar White	https://cdn2.cellphones.com.vn/insecure/rs:fill:300:300/q:100/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-18-pro-max-01.jpg	1850000.00	1572500.00	3	Combo Phụ Kiện Lập Trình & Gear - Giảm 15%	277500.00	2	3145000.00	f	1200000
152	100	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5007200.00	6	Đổi Mới Không Gian Sống SmartHome - Giảm 12%	682800.00	1	5007200.00	f	4270000
153	101	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	https://cdn2.cellphones.com.vn/insecure/rs:fill:300:300/q:100/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-18-pro-max-01.jpg	14990000.00	13191200.00	6	Đổi Mới Không Gian Sống SmartHome - Giảm 12%	1798800.00	3	39573600.00	f	11240000
154	102	10	Chuột công thái học không dây Logitech MX Master 3S	Đen Graphite	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/m/x/mx-master-3s.png	2190000.00	1861500.00	3	Combo Phụ Kiện Lập Trình & Gear - Giảm 15%	328500.00	2	3723000.00	f	1640000
155	103	1	Laptop ASUS Zenbook 14 OLED UX3405	Xanh Ponder Blue - Ultra 5 - 16GB / 512GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	24990000.00	23490000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	1	23490000.00	f	18740000
156	104	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen Nhám Stealth Black	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/c/u/cu-sac-anker-nano-45w-a121d-ip18_2__1.png	1090000.00	872000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	218000.00	15	13080000.00	f	820000
157	105	1	Laptop ASUS Zenbook 14 OLED UX3405	Xanh Ponder Blue - Ultra 5 - 16GB / 512GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	24990000.00	22990000.00	7	Mùa Tựu Trường Back to School - Giảm 2.000.000đ Laptop	2000000.00	3	68970000.00	f	18740000
158	106	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/s/o/sony-wh-1000xm5.png	6990000.00	6291000.00	1	Lễ Hội Âm Thanh Đỉnh Cao - Giảm 10%	699000.00	1	6291000.00	f	5240000
159	107	7	Bàn phím cơ không dây FL-Esports GP75	Taro Purple / Switch Kailh Box Jellyfish / 3 Mode	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/b/a/ban-phim-co-fl-esports-gp75-taro.png	2190000.00	1861500.00	3	Combo Phụ Kiện Lập Trình & Gear - Giảm 15%	328500.00	4	7446000.00	f	1640000
160	108	2	Laptop ASUS Zenbook 14 OLED UX3405	Intel Core Ultra 7 / 32GB RAM / 1TB SSD / Bạc Foggy Silver	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	31990000.00	30490000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	2	60980000.00	f	23990000
161	109	3	Laptop Gaming Acer Nitro V 15	Core i5-13420H / RTX 4050 6GB / 16GB / 512GB / Đen Obsidian	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/c/acer-nitro-5.png	21490000.00	19990000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	1	19990000.00	f	16120000
162	109	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	Đen Viền Bạc Màn Hình LCD 140W Công Suất Cao	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/p/i/pin-anker-737-24000mah.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	1	1992000.00	f	1870000
163	110	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	Đen Viền Bạc Màn Hình LCD 140W Công Suất Cao	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/p/i/pin-anker-737-24000mah.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	1	1992000.00	f	1870000
164	110	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White (Cảm biến điều chỉnh ánh sáng thông minh)	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/d/e/den-ban-yeelight-smart.png	990000.00	871200.00	6	Đổi Mới Không Gian Sống SmartHome - Giảm 12%	118800.00	1	871200.00	t	740000
165	111	1	Laptop ASUS Zenbook 14 OLED UX3405	Intel Core Ultra 5 / 16GB RAM / 512GB SSD / Xanh Ponder Blue	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	24990000.00	23490000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	1	23490000.00	f	18740000
166	111	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD 120Hz IPS Black / USB-C Hub 90W	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-dell-ultrasharp-u2724d.png	10990000.00	10190000.00	4	Tuần Lễ Màn Hình Đồ Họa & Gaming - Giảm 800.000đ	800000.00	2	20380000.00	f	8240000
167	111	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	Đen Viền Bạc Màn Hình LCD 140W Công Suất Cao	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/p/i/pin-anker-737-24000mah.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	1	1992000.00	f	1870000
168	112	3	Laptop Gaming Acer Nitro V 15	Đen Obsidian - i5-13420H - 16GB / 512GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/c/acer-nitro-5.png	21490000.00	19990000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	1	19990000.00	t	16120000
169	113	1	Laptop ASUS Zenbook 14 OLED UX3405	Xanh Ponder Blue - Ultra 5 - 16GB / 512GB	\N	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	t	18700000
170	113	9	Chuột công thái học không dây Logitech MX Master 3S	Xám Nhạt Pale Grey	\N	2190000.00	2190000.00	\N	\N	0.00	2	4380000.00	t	1600000
171	114	19	iPhone Dou	Trời đêm - 256GB	\N	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	t	49500000
172	114	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen Nhám Stealth Black	\N	1090000.00	1090000.00	\N	\N	0.00	2	2180000.00	f	780000
173	115	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	\N	10990000.00	10990000.00	\N	\N	0.00	2	21980000.00	t	8200000
174	115	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	\N	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	t	5200000
175	116	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	\N	21490000.00	21490000.00	\N	\N	0.00	2	42980000.00	t	16200000
176	116	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar White	\N	1850000.00	1850000.00	\N	\N	0.00	2	3700000.00	f	1200000
177	117	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	\N	14990000.00	14990000.00	\N	\N	0.00	2	29980000.00	t	11200000
178	117	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	\N	990000.00	990000.00	\N	\N	0.00	3	2970000.00	f	700000
179	118	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	\N	5690000.00	5690000.00	\N	\N	0.00	3	17070000.00	t	4250000
180	118	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	\N	2490000.00	2490000.00	\N	\N	0.00	3	7470000.00	f	1800000
181	118	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	\N	6490000.00	6490000.00	\N	\N	0.00	2	12980000.00	t	4850000
182	119	2	Laptop ASUS Zenbook 14 OLED UX3405	Bạc Foggy Silver - Ultra 7 - 32GB / 1TB	\N	31990000.00	31990000.00	\N	\N	0.00	2	63980000.00	t	24000000
183	119	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	\N	5690000.00	5690000.00	\N	\N	0.00	2	11380000.00	t	4250000
184	120	21	iPhone Dou	Trời đêm - 512GB	\N	71490000.00	71490000.00	\N	\N	0.00	1	71490000.00	t	54000000
185	120	5	Tai nghe chụp tai Sony WH-1000XM5	Bạc Ánh Kim Platinum Silver	\N	6990000.00	6990000.00	\N	\N	0.00	2	13980000.00	t	5200000
186	121	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	\N	21490000.00	21490000.00	\N	\N	0.00	2	42980000.00	t	16200000
187	121	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	\N	6490000.00	6490000.00	\N	\N	0.00	3	19470000.00	t	4850000
188	122	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	\N	14990000.00	14990000.00	\N	\N	0.00	3	44970000.00	t	11200000
189	122	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	\N	990000.00	990000.00	\N	\N	0.00	4	3960000.00	f	700000
190	123	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	\N	10990000.00	10990000.00	\N	\N	0.00	3	32970000.00	t	8200000
191	123	10	Chuột công thái học không dây Logitech MX Master 3S	Đen Graphite	\N	2190000.00	2190000.00	\N	\N	0.00	4	8760000.00	t	1600000
192	124	7	Bàn phím cơ không dây FL-Esports GP75	Taro Purple - Kailh Box Jellyfish	\N	2190000.00	2190000.00	\N	\N	0.00	4	8760000.00	t	1550000
193	124	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	\N	2490000.00	2490000.00	\N	\N	0.00	4	9960000.00	t	1800000
194	124	15	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Bạc Titanium Silver	\N	1090000.00	1090000.00	\N	\N	0.00	5	5450000.00	f	780000
195	125	21	iPhone Dou	Trời đêm - 512GB	\N	71490000.00	71490000.00	\N	\N	0.00	2	142980000.00	t	54000000
196	125	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	\N	5690000.00	5690000.00	\N	\N	0.00	3	17070000.00	t	4250000
197	126	1	Laptop ASUS Zenbook 14 OLED UX3405	Xanh Ponder Blue - Ultra 5 - 16GB / 512GB	\N	24990000.00	24990000.00	\N	\N	0.00	3	74970000.00	t	18700000
198	126	9	Chuột công thái học không dây Logitech MX Master 3S	Xám Nhạt Pale Grey	\N	2190000.00	2190000.00	\N	\N	0.00	3	6570000.00	t	1600000
199	127	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	\N	21490000.00	21490000.00	\N	\N	0.00	3	64470000.00	t	16200000
200	127	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	\N	10990000.00	10990000.00	\N	\N	0.00	2	21980000.00	t	8200000
201	128	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	\N	14990000.00	14990000.00	\N	\N	0.00	3	44970000.00	t	11200000
202	128	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	\N	6990000.00	6990000.00	\N	\N	0.00	3	20970000.00	t	5200000
203	129	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	\N	6490000.00	6490000.00	\N	\N	0.00	4	25960000.00	t	4850000
204	129	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar White	\N	1850000.00	1850000.00	\N	\N	0.00	5	9250000.00	t	1200000
205	130	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	\N	2490000.00	2490000.00	\N	\N	0.00	6	14940000.00	t	1800000
206	130	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen Nhám Stealth Black	\N	1090000.00	1090000.00	\N	\N	0.00	6	6540000.00	f	780000
207	130	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	\N	990000.00	990000.00	\N	\N	0.00	5	4950000.00	f	700000
208	131	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/l/g/lg-ultragear-27gr75q.png	6490000.00	6490000.00	\N	\N	0.00	3	19470000.00	f	4870000
209	132	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-512gb.jpg	64990000.00	64990000.00	\N	\N	0.00	2	129980000.00	f	48740000
210	133	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	https://cdn2.cellphones.com.vn/insecure/rs:fill:300:300/q:100/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-18-pro-max-01.jpg	14990000.00	14990000.00	\N	\N	0.00	2	29980000.00	f	11240000
211	134	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White (Hộp sạc MagSafe USB-C)	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
212	135	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-512gb.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	48740000
213	136	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/g/r/group_561_10__6.png	2490000.00	1992000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	498000.00	29	57768000.00	f	1870000
214	137	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5007200.00	6	Đổi Mới Không Gian Sống SmartHome - Giảm 12%	682800.00	1	5007200.00	f	4270000
215	138	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng Tinh Khôi - Quốc Tế Trạm Giặt Sấy Toàn Diện	https://cdn2.cellphones.com.vn/insecure/rs:fill:300:300/q:100/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-18-pro-max-01.jpg	14990000.00	13191200.00	6	Đổi Mới Không Gian Sống SmartHome - Giảm 12%	1798800.00	3	39573600.00	f	11240000
216	139	1	Laptop ASUS Zenbook 14 OLED UX3405	Xanh Ponder Blue - Ultra 5 - 16GB / 512GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	24990000.00	23490000.00	2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	1500000.00	1	23490000.00	f	18740000
217	140	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen Nhám Stealth Black	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/c/u/cu-sac-anker-nano-45w-a121d-ip18_2__1.png	1090000.00	872000.00	5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	218000.00	15	13080000.00	f	820000
218	141	1	Laptop ASUS Zenbook 14 OLED UX3405	Xanh Ponder Blue - Ultra 5 - 16GB / 512GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	24990000.00	22990000.00	7	Mùa Tựu Trường Back to School - Giảm 2.000.000đ Laptop	2000000.00	3	68970000.00	f	18740000
219	142	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	2	21980000.00	f	8240000
220	143	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	2	3700000.00	f	1200000
221	143	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	2	12980000.00	f	4870000
222	143	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	3	2970000.00	f	740000
223	144	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	2	13980000.00	f	5240000
224	144	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	2	4980000.00	f	1800000
225	144	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	3	2970000.00	f	740000
226	145	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	2	21980000.00	f	8240000
227	146	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	2	3700000.00	f	1200000
228	146	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	2	12980000.00	f	4870000
229	146	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	3	2970000.00	f	740000
230	147	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	2	13980000.00	f	5240000
231	147	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	2	4980000.00	f	1800000
232	147	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	3	2970000.00	f	740000
233	148	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	2	21980000.00	f	8240000
234	149	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	2	3700000.00	f	1200000
235	149	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	2	12980000.00	f	4870000
236	149	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	3	2970000.00	f	740000
237	150	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	2	13980000.00	f	5240000
238	150	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	2	4980000.00	f	1800000
239	150	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	3	2970000.00	f	740000
240	151	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
241	151	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
242	151	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
243	152	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
244	152	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
245	153	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
246	153	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
247	154	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
248	154	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
249	155	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
250	155	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
251	156	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
252	156	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
253	157	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
254	157	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
255	158	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
256	158	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
257	159	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
258	159	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
259	160	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
260	160	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
261	160	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
262	161	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
263	161	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
264	161	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	1	2490000.00	f	1800000
265	162	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
266	162	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
267	162	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
268	163	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
269	163	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
270	164	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
271	164	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
272	165	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
273	165	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
274	166	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
275	166	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
276	166	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
277	167	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
278	167	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
279	168	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
280	168	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
281	169	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
282	169	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
283	169	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
284	170	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
285	170	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
286	170	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
287	171	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
288	171	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
289	172	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
290	172	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
291	173	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
292	173	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
293	174	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
294	174	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
295	175	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
296	175	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
297	175	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	1	2490000.00	f	1800000
298	176	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
299	176	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
300	176	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
301	177	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
302	177	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
303	178	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
304	178	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
305	178	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
306	178	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
307	179	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
308	179	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
309	179	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	1	2490000.00	f	1800000
310	180	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
311	180	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
312	180	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
313	181	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
314	181	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
315	181	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
316	182	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
317	182	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
318	183	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
319	183	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
320	184	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
321	184	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
322	184	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	1	2490000.00	f	1800000
323	185	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
324	185	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
325	185	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
326	186	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
327	186	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
328	186	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
329	187	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
330	187	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
331	187	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
332	188	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
333	188	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
334	189	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
335	189	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
336	190	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
337	190	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
338	191	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
339	191	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
340	192	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
341	192	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
342	193	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
343	193	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
344	194	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
345	194	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
346	195	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
347	195	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
348	196	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
349	196	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
350	196	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
351	197	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
352	197	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
353	197	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	1	2490000.00	f	1800000
354	198	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
355	198	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
356	198	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
357	199	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
358	199	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
359	200	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
360	200	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
361	201	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
362	201	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
363	202	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
364	202	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
365	202	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
366	203	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
367	203	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
368	204	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
369	204	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
370	205	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
371	205	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
372	205	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
373	206	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
374	206	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
375	206	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
376	207	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
377	207	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
378	208	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
379	208	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
380	209	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
381	209	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
382	210	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
383	210	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
384	211	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
385	211	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
386	211	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
387	212	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
388	212	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
389	213	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
390	213	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	1	2490000.00	f	1800000
391	214	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
392	214	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
393	214	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	1	2490000.00	f	1800000
394	215	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
395	215	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
396	215	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
397	216	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
398	216	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
399	216	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
400	217	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
401	217	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
402	218	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
403	218	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
404	219	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
405	219	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
406	220	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
407	220	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
408	220	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	1	2490000.00	f	1800000
409	221	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
410	221	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
411	221	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
412	222	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
413	222	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
414	222	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
415	223	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
416	223	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
417	223	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
418	224	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
419	224	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
420	225	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
421	225	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
422	226	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
423	226	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
424	227	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
425	227	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
426	228	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
427	228	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
428	229	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
429	229	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
430	230	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
431	230	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
432	231	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
433	231	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
434	232	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
435	232	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
436	232	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
437	233	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
438	233	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
439	233	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	1	2490000.00	f	1800000
440	234	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
441	234	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
442	234	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
443	235	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
444	235	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
445	236	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
446	236	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
447	237	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
448	237	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
449	238	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
450	238	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
451	239	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
452	239	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
453	240	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
454	240	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
455	241	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
456	241	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
457	241	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
458	242	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
459	242	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
460	242	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
461	243	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
462	243	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
463	244	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
464	244	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
465	245	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
466	245	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
467	246	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
468	246	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
469	247	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
470	247	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
471	247	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
472	248	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
473	248	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
474	249	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
475	249	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	1	2490000.00	f	1800000
476	250	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
477	250	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
478	250	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	1	2490000.00	f	1800000
479	251	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
480	251	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
481	251	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
482	252	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
483	252	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
484	252	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
485	253	1	Laptop ASUS Zenbook 14 OLED UX3405	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	24990000.00	24990000.00	\N	\N	0.00	1	24990000.00	f	18740000
486	253	9	Chuột công thái học không dây Logitech MX Master 3S	Xám	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	2190000.00	2190000.00	\N	\N	0.00	1	2190000.00	f	1640000
487	254	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
488	254	11	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	Trắng White	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	5690000.00	5690000.00	\N	\N	0.00	1	5690000.00	f	4270000
489	255	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
490	255	12	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	27 inch 2K QHD (2560x1440)	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	10990000.00	10990000.00	\N	\N	0.00	1	10990000.00	f	8240000
491	256	3	Laptop Gaming Acer Nitro V 15	i5-13420H - 16GB / 512GB - Đen Obsidian	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	21490000.00	21490000.00	\N	\N	0.00	1	21490000.00	f	16120000
492	256	8	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	Trắng	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	14990000.00	14990000.00	\N	\N	0.00	1	14990000.00	f	11220000
493	256	16	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	24,000mAh (140W Max)	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	2490000.00	2490000.00	\N	\N	0.00	1	2490000.00	f	1800000
494	257	4	Tai nghe chụp tai Sony WH-1000XM5	Đen Nhám Midnight Black	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	6990000.00	6990000.00	\N	\N	0.00	1	6990000.00	f	5240000
495	257	13	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	165Hz Fast IPS	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	6490000.00	6490000.00	\N	\N	0.00	1	6490000.00	f	4870000
496	257	17	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	Trắng White	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	990000.00	990000.00	\N	\N	0.00	1	990000.00	f	740000
497	258	6	Bàn phím cơ không dây FL-Esports GP75	Gateron Pro Yellow - Polar Night	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	1850000.00	1850000.00	\N	\N	0.00	1	1850000.00	f	1200000
498	258	14	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	Đen	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	1090000.00	1090000.00	\N	\N	0.00	1	1090000.00	f	820000
499	258	19	iPhone Dou	Trời đêm - 256GB	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	64990000.00	64990000.00	\N	\N	0.00	1	64990000.00	f	40000000
\.


--
-- Data for Name: order_promotions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.order_promotions (order_promotion_id, campaign_id, name, description, min_order_value, max_discount_amount, discount_type, discount_value, is_active, created_at) FROM stdin;
36	1	Ưu Đãi Đơn Hàng Từ 5 Triệu - Giảm 3% (Tối đa 300K)	Tự động giảm 3% (tối đa 300.000đ) cho mọi đơn hàng đạt giá trị từ 5.000.000đ sau khuyến mãi sản phẩm.	5000000.00	300000.00	PERCENTAGE	3.00	t	2026-12-11 13:58:43.02554+00
37	1	Đặc Quyền Đơn Lớn Từ 15 Triệu - Giảm 700.000đ	Tự động giảm trực tiếp 700.000đ cho đơn hàng từ 15.000.000đ sau khuyến mãi sản phẩm (có thể cộng dồn Voucher).	15000000.00	\N	FIXED_AMOUNT	700000.00	t	2026-12-11 13:58:43.02554+00
38	2	Mừng Giáng Sinh - Đơn từ 8 Triệu giảm 5% (Tối đa 500K)	Tự động giảm 5% (tối đa 500.000đ) cho hóa đơn đạt từ 8.000.000đ sau ưu đãi sản phẩm.	8000000.00	500000.00	PERCENTAGE	5.00	t	2026-12-14 06:51:37.234829+00
\.


--
-- Data for Name: orders; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.orders (order_id, order_code, user_id, receiver_name, receiver_phone, shipping_address, notes, order_status, payment_method, payment_status, subtotal_amount, voucher_id, voucher_code, voucher_title, voucher_discount_amount, total_amount, created_at, updated_at, paid_at, cancelled_at, cancellation_reason, updated_by_user_id, assigned_staff_id, order_promotion_id, order_promotion_name, order_promotion_discount_amount) FROM stdin;
5	ORD-20261022-D9514D	5	Nguyễn Huy Hoàng	0795419019	123 An Dương Vương, TP. Hồ Chí Minh	alo	DELIVERED	COD	PAID	7446000.00	\N	\N	\N	0.00	7446000.00	2026-02-27 03:00:00+00	2026-02-27 07:00:00+00	2026-02-27 07:00:00+00	\N	\N	8	1	\N	\N	0.00
4	ORD-20261021-E0F69D	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	[VIETQR | MBBank - STK: 0372933562 - NGUYEN HONG SON]	DELIVERED	BANK_TRANSFER	PAID	2616000.00	\N	\N	\N	0.00	2616000.00	2026-03-28 03:00:00+00	2026-03-28 07:00:00+00	2026-03-28 07:00:00+00	\N	\N	3	3	\N	\N	0.00
38	ORD-20261126-Q4IP02	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	Đơn hàng Quý 4 - iPhone Dou	DELIVERED	BANK_TRANSFER	PAID	129980000.00	\N	\N	\N	0.00	129980000.00	2026-04-07 03:00:00+00	2026-04-07 07:00:00+00	2026-04-07 07:00:00+00	\N	\N	3	8	\N	\N	0.00
1	ORD-20261018-B67852	5	Nguyễn Văn Khách Hàng	0795419091	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	6291000.00	\N	\N	\N	0.00	6291000.00	2026-04-24 03:00:00+00	2026-04-24 07:00:00+00	2026-04-24 07:00:00+00	\N	\N	1	3	\N	\N	0.00
6	ORD-20261022-025199	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	[VIETQR | MBBank - STK: 0372933562 - NGUYEN HONG SON]	DELIVERED	BANK_TRANSFER	PAID	1992000.00	\N	\N	\N	0.00	1992000.00	2026-05-28 03:00:00+00	2026-05-28 07:00:00+00	2026-05-28 07:00:00+00	\N	\N	3	8	\N	\N	0.00
42	ORD-20261208-672043	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	57768000.00	4	VIPMEGA500K	Đặc Quyền Khách Hàng VIP - Giảm 500.000đ	500000.00	57268000.00	2026-06-14 03:00:00+00	2026-06-14 07:00:00+00	2026-06-14 07:00:00+00	\N	\N	1	8	\N	\N	0.00
2	ORD-20261018-805CC7	5	Nguyễn Văn ABC	0795419019	273 An Dương Vương, TP. Hồ Chí Minh	gọi trước khi giao	DELIVERED	COD	PAID	872000.00	\N	\N	\N	0.00	872000.00	2026-06-27 03:00:00+00	2026-06-27 07:00:00+00	2026-06-27 07:00:00+00	\N	\N	8	1	\N	\N	0.00
56	ORD-20261211-EDD2F7	\N	Phan Huy Cường	098765432	HQC Plaza, Phường Bình Đông	\N	DELIVERED	BANK_TRANSFER	PAID	39573600.00	\N	\N	\N	0.00	39573600.00	2026-07-17 03:00:00+00	2026-07-17 07:00:00+00	2026-07-17 07:00:00+00	\N	\N	1	3	\N	\N	0.00
40	ORD-20261208-AD723E	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	5690000.00	3	FLASHSALE10	Siêu Hội Mua Sắm - Giảm 10% (Tối đa 300K)	300000.00	5390000.00	2026-08-28 03:00:00+00	2026-08-28 07:00:00+00	2026-08-28 07:00:00+00	\N	\N	1	8	\N	\N	0.00
9	ORD-20261023-EF3B38	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	CANCELLED	COD	PENDING	871200.00	\N	\N	\N	0.00	871200.00	2026-10-23 00:14:21.341464+00	2026-10-23 00:14:44.38202+00	\N	2026-10-23 00:14:44.38202+00	Khách hàng yêu cầu hủy đơn.	5	\N	\N	\N	0.00
7	ORD-20261022-D87A57	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	đơn hàng số lượng lớn, gọi trước khi giao	DELIVERED	COD	PAID	60980000.00	\N	\N	\N	0.00	60980000.00	2026-10-09 03:00:00+00	2026-10-09 07:00:00+00	2026-10-09 07:00:00+00	\N	\N	3	3	\N	\N	0.00
37	ORD-20261124-Q4LG01	5	Nguyễn Huy Hoàng	0795419019	123 An Dương Vương, TP. Hồ Chí Minh	Đơn hàng Quý 4 - Màn hình LG UltraGear	DELIVERED	BANK_TRANSFER	PAID	19470000.00	\N	\N	\N	0.00	19470000.00	2026-11-16 03:00:00+00	2026-11-16 07:00:00+00	2026-11-16 07:00:00+00	\N	\N	8	8	\N	\N	0.00
65	ORD-20261211-DD6FE2	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	[VIETQR | MBBank - STK: 0372933562 - NGUYEN HONG SON]	DELIVERED	BANK_TRANSFER	PAID	13080000.00	2	TECHSTORE100K	Ưu Đãi Công Nghệ - Giảm 100.000đ	100000.00	12680000.00	2026-11-24 03:00:00+00	2026-11-24 07:00:00+00	2026-11-24 07:00:00+00	\N	\N	1	3	36	Ưu Đãi Đơn Hàng Từ 5 Triệu - Giảm 3% (Tối đa 300K)	300000.00
3	ORD-20261020-A97570	5	Nguyễn Huy Hoàng	0771233455	Ấp Thanh Bình, xã Tân Long, huyện Mang Thít, Tỉnh Vĩnh Long, TP. Hồ Chí Minh	giao đi đừng gọi	DELIVERED	COD	PENDING	3984000.00	\N	\N	\N	0.00	3984000.00	2026-10-20 09:36:50.205476+00	2026-10-20 09:40:14.851622+00	\N	\N	\N	3	3	\N	\N	0.00
8	ORD-20261023-07ADE7	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	CANCELLED	COD	PENDING	10190000.00	\N	\N	\N	0.00	10190000.00	2026-10-23 00:12:44.836109+00	2026-10-23 00:13:14.171319+00	\N	2026-10-23 00:13:14.171319+00	không đảm bảo điều kiện giao hàng	8	8	\N	\N	0.00
11	ORD-20261023-A2DB17	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PENDING	1861500.00	\N	\N	\N	0.00	1861500.00	2026-10-23 03:03:13.948772+00	2026-11-11 12:40:18.315032+00	\N	\N	\N	1	3	\N	\N	0.00
15	ORD-20261119-37F78F	15	Nguyễn Thành Đức	0923219754	1A, TP. Hồ Chí Minh	\N	DELIVERED	COD	PENDING	6291000.00	\N	\N	\N	0.00	6291000.00	2026-11-19 00:52:57.99697+00	2026-11-19 00:53:29.345517+00	\N	\N	\N	1	8	\N	\N	0.00
31	ORD-2026Q3-001	15	Nguyễn Thành Đức	0909445566	88 Võ Văn Tần, Q.3, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	160050000.00	\N	\N	\N	0.00	160050000.00	2026-01-12 03:00:00+00	2026-01-12 07:00:00+00	2026-01-12 07:00:00+00	\N	\N	3	1	\N	\N	0.00
13	ORD-20261027-DAF6C6	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	2863200.00	\N	\N	\N	0.00	2863200.00	2026-01-25 03:00:00+00	2026-01-25 07:00:00+00	2026-01-25 07:00:00+00	\N	\N	3	8	\N	\N	0.00
33	ORD-2026Q3-003	17	Phùng Phú Tài	0966554433	19 Nguyễn Thị Minh Khai, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	86450000.00	\N	\N	\N	0.00	86450000.00	2026-02-08 03:00:00+00	2026-02-08 07:00:00+00	2026-02-08 07:00:00+00	\N	\N	3	8	\N	\N	0.00
34	ORD-2026Q3-004	5	Nguyễn Huy Hoàng	0912345678	123 Nguyễn Huệ, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	65940000.00	\N	\N	\N	0.00	65940000.00	2026-02-16 03:00:00+00	2026-02-16 07:00:00+00	2026-02-16 07:00:00+00	\N	\N	8	1	\N	\N	0.00
30	ORD-2026Q2-006	7	Ngô Đức Huy	0938112233	45 Lê Lợi, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	24170000.00	\N	\N	\N	0.00	24170000.00	2026-02-24 03:00:00+00	2026-02-24 07:00:00+00	2026-02-24 07:00:00+00	\N	\N	8	3	\N	\N	0.00
25	ORD-2026Q2-001	7	Ngô Đức Huy	0938112233	45 Lê Lợi, Q.1, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	75360000.00	\N	\N	\N	0.00	75360000.00	2026-03-06 03:00:00+00	2026-03-06 07:00:00+00	2026-03-06 07:00:00+00	\N	\N	3	3	\N	\N	0.00
36	ORD-2026Q3-006	15	Nguyễn Thành Đức	0909445566	88 Võ Văn Tần, Q.3, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	26430000.00	\N	\N	\N	0.00	26430000.00	2026-03-22 03:00:00+00	2026-03-22 07:00:00+00	2026-03-22 07:00:00+00	\N	\N	8	1	\N	\N	0.00
32	ORD-2026Q3-002	16	Nguyễn Hồng Sơn	0977889900	22 Điện Biên Phủ, Bình Thạnh, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	81540000.00	\N	\N	\N	0.00	81540000.00	2026-05-09 03:00:00+00	2026-05-09 07:00:00+00	2026-05-09 07:00:00+00	\N	\N	8	3	\N	\N	0.00
28	ORD-2026Q2-004	17	Phùng Phú Tài	0966554433	19 Nguyễn Thị Minh Khai, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	48930000.00	\N	\N	\N	0.00	48930000.00	2026-05-18 03:00:00+00	2026-05-18 07:00:00+00	2026-05-18 07:00:00+00	\N	\N	8	8	\N	\N	0.00
24	ORD-2026Q1-006	5	Nguyễn Huy Hoàng	0912345678	123 Nguyễn Huệ, Q.1, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	37520000.00	\N	\N	\N	0.00	37520000.00	2026-05-25 03:00:00+00	2026-05-25 07:00:00+00	2026-05-25 07:00:00+00	\N	\N	8	1	\N	\N	0.00
27	ORD-2026Q2-003	16	Nguyễn Hồng Sơn	0977889900	22 Điện Biên Phủ, Bình Thạnh, TP.HCM	\N	DELIVERED	COD	PAID	62450000.00	\N	\N	\N	0.00	62450000.00	2026-06-05 03:00:00+00	2026-06-05 07:00:00+00	2026-06-05 07:00:00+00	\N	\N	3	1	\N	\N	0.00
23	ORD-2026Q1-005	17	Phùng Phú Tài	0966554433	19 Nguyễn Thị Minh Khai, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	32950000.00	\N	\N	\N	0.00	32950000.00	2026-06-22 03:00:00+00	2026-06-22 07:00:00+00	2026-06-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
26	ORD-2026Q2-002	15	Nguyễn Thành Đức	0909445566	88 Võ Văn Tần, Q.3, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	85470000.00	\N	\N	\N	0.00	85470000.00	2026-07-08 03:00:00+00	2026-07-08 07:00:00+00	2026-07-08 07:00:00+00	\N	\N	8	1	\N	\N	0.00
12	ORD-20261027-C4A975	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	gọi khi giao	DELIVERED	COD	PAID	21982000.00	1	CHAOBANMOI50K	Voucher Chào Bạn Mới - Giảm 50.000đ	50000.00	21932000.00	2026-07-25 03:00:00+00	2026-07-25 07:00:00+00	2026-07-25 07:00:00+00	\N	\N	3	8	\N	\N	0.00
14	ORD-20261110-602444	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	45862000.00	6	GEARPRO15	Bàn Phím & Chuột Gear Pro - Giảm 15%	250000.00	45612000.00	2026-08-15 03:00:00+00	2026-08-15 07:00:00+00	2026-08-15 07:00:00+00	\N	\N	1	1	\N	\N	0.00
20	ORD-2026Q1-002	7	Ngô Đức Huy	0938112233	45 Lê Lợi, Q.1, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	67170000.00	\N	\N	\N	0.00	67170000.00	2026-09-07 03:00:00+00	2026-09-07 07:00:00+00	2026-09-07 07:00:00+00	\N	\N	8	3	\N	\N	0.00
21	ORD-2026Q1-003	15	Nguyễn Thành Đức	0909445566	88 Võ Văn Tần, Q.3, TP.HCM	\N	DELIVERED	COD	PAID	28970000.00	\N	\N	\N	0.00	28970000.00	2026-09-16 03:00:00+00	2026-09-16 07:00:00+00	2026-09-16 07:00:00+00	\N	\N	3	8	\N	\N	0.00
64	ORD-20261211-16365A	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi	\N	DELIVERED	BANK_TRANSFER	PAID	23490000.00	5	LAPTOPGAMING1TR	Chiến Game Thả Ga - Giảm 1.000.000đ Laptop	1000000.00	21790000.00	2026-09-23 03:00:00+00	2026-09-23 07:00:00+00	2026-09-23 07:00:00+00	\N	\N	1	1	37	Đặc Quyền Đơn Lớn Từ 15 Triệu - Giảm 700.000đ	700000.00
57	ORD-20261211-630D3A	17	Phùng Phú Tài	0987654321	273 An Dương Vương	\N	DELIVERED	BANK_TRANSFER	PAID	3723000.00	3	FLASHSALE10	Siêu Hội Mua Sắm - Giảm 10% (Tối đa 300K)	300000.00	3423000.00	2026-09-27 03:00:00+00	2026-09-27 07:00:00+00	2026-09-27 07:00:00+00	\N	\N	8	3	\N	\N	0.00
39	ORD-20261128-Q4RB03	5	Nguyễn Huy Hoàng	0795419019	123 An Dương Vương, TP. Hồ Chí Minh	Đơn hàng Quý 4 - Robot Xiaomi Dreame L10s Ultra	DELIVERED	BANK_TRANSFER	PAID	29980000.00	\N	\N	\N	0.00	29980000.00	2026-10-18 03:00:00+00	2026-10-18 07:00:00+00	2026-10-18 07:00:00+00	\N	\N	8	8	\N	\N	0.00
16	ORD-20261119-AA3225	17	Phùng Phú Tài	0987654321	273, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	19990000.00	\N	\N	\N	0.00	19990000.00	2026-10-25 03:00:00+00	2026-10-25 07:00:00+00	2026-10-25 07:00:00+00	\N	\N	1	1	\N	\N	0.00
10	ORD-20261023-9FE116	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	5121000.00	\N	\N	\N	0.00	5121000.00	2026-10-29 03:00:00+00	2026-10-29 07:00:00+00	2026-10-29 07:00:00+00	\N	\N	8	3	\N	\N	0.00
41	ORD-20261208-E823EB	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	64990000.00	2	TECHSTORE100K	Ưu Đãi Công Nghệ - Giảm 100.000đ	100000.00	64890000.00	2026-11-08 03:00:00+00	2026-11-08 07:00:00+00	2026-11-08 07:00:00+00	\N	\N	1	1	\N	\N	0.00
17	ORD-20261130-8A3C13	1	Nguyễn Huy Hoàng	0901234567	Quận 1, TP. Hồ Chí Minh	Đơn hàng kiểm tra cập nhật giá vốn COGS	DELIVERED	COD	PAID	3145000.00	\N	\N	\N	0.00	3145000.00	2026-11-28 03:00:00+00	2026-11-28 07:00:00+00	2026-11-28 07:00:00+00	\N	\N	1	1	\N	\N	0.00
55	ORD-20261211-FD8FB1	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi	\N	DELIVERED	COD	PAID	5007200.00	\N	\N	\N	0.00	5007200.00	2026-12-08 03:00:00+00	2026-12-08 07:00:00+00	2026-12-08 07:00:00+00	\N	\N	1	8	\N	\N	0.00
66	ORD-20261214-7937E7	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	68970000.00	9	SINHNHATVIP20	Mừng Sinh Nhật Khách Hàng - Giảm 20%	500000.00	67770000.00	2026-12-12 03:00:00+00	2026-12-12 07:00:00+00	2026-12-12 07:00:00+00	\N	\N	1	3	37	Đặc Quyền Đơn Lớn Từ 15 Triệu - Giảm 700.000đ	700000.00
29	ORD-2026Q2-005	5	Nguyễn Huy Hoàng	0912345678	123 Nguyễn Huệ, Q.1, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	41730000.00	\N	\N	\N	0.00	41730000.00	2026-12-18 03:00:00+00	2026-12-18 07:00:00+00	2026-12-18 07:00:00+00	\N	\N	3	1	\N	\N	0.00
19	ORD-2026Q1-001	5	Nguyễn Huy Hoàng	0912345678	123 Nguyễn Huệ, Q.1, TP.HCM	Giao giờ hành chính	DELIVERED	BANK_TRANSFER	PAID	29370000.00	\N	\N	\N	0.00	29370000.00	2026-01-18 03:00:00+00	2026-01-18 07:00:00+00	2026-01-18 07:00:00+00	\N	\N	3	3	\N	\N	0.00
35	ORD-2026Q3-005	7	Ngô Đức Huy	0938112233	45 Lê Lợi, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	35210000.00	\N	\N	\N	0.00	35210000.00	2026-03-14 03:00:00+00	2026-03-14 07:00:00+00	2026-03-14 07:00:00+00	\N	\N	3	8	\N	\N	0.00
22	ORD-2026Q1-004	16	Nguyễn Hồng Sơn	0977889900	22 Điện Biên Phủ, Bình Thạnh, TP.HCM	\N	DELIVERED	COD	PAID	46680000.00	\N	\N	\N	0.00	46680000.00	2026-04-15 03:00:00+00	2026-04-15 07:00:00+00	2026-04-15 07:00:00+00	\N	\N	8	1	\N	\N	0.00
67	ORD-2025-H1	5	Nguyễn Văn Khách Hàng	0795419091	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	6291000.00	\N	\N	\N	0.00	6291000.00	2025-04-24 03:00:00+00	2025-04-24 07:00:00+00	2025-04-24 07:00:00+00	\N	\N	1	3	\N	\N	0.00
68	ORD-2025-H5	5	Nguyễn Huy Hoàng	0795419019	123 An Dương Vương, TP. Hồ Chí Minh	alo	DELIVERED	COD	PAID	7446000.00	\N	\N	\N	0.00	7446000.00	2025-02-27 03:00:00+00	2025-02-27 07:00:00+00	2025-02-27 07:00:00+00	\N	\N	8	1	\N	\N	0.00
69	ORD-2025-H7	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	đơn hàng số lượng lớn, gọi trước khi giao	DELIVERED	COD	PAID	60980000.00	\N	\N	\N	0.00	60980000.00	2025-10-09 03:00:00+00	2025-10-09 07:00:00+00	2025-10-09 07:00:00+00	\N	\N	3	3	\N	\N	0.00
70	ORD-2025-H10	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	5121000.00	\N	\N	\N	0.00	5121000.00	2025-10-29 03:00:00+00	2025-10-29 07:00:00+00	2025-10-29 07:00:00+00	\N	\N	8	3	\N	\N	0.00
71	ORD-2025-H12	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	gọi khi giao	DELIVERED	COD	PAID	21982000.00	1	CHAOBANMOI50K	Voucher Chào Bạn Mới - Giảm 50.000đ	50000.00	21932000.00	2025-07-25 03:00:00+00	2025-07-25 07:00:00+00	2025-07-25 07:00:00+00	\N	\N	3	8	\N	\N	0.00
72	ORD-2025-H13	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	2863200.00	\N	\N	\N	0.00	2863200.00	2025-01-25 03:00:00+00	2025-01-25 07:00:00+00	2025-01-25 07:00:00+00	\N	\N	3	8	\N	\N	0.00
73	ORD-2025-H14	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	45862000.00	6	GEARPRO15	Bàn Phím & Chuột Gear Pro - Giảm 15%	250000.00	45612000.00	2025-08-15 03:00:00+00	2025-08-15 07:00:00+00	2025-08-15 07:00:00+00	\N	\N	1	1	\N	\N	0.00
74	ORD-2025-H16	17	Phùng Phú Tài	0987654321	273, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	19990000.00	\N	\N	\N	0.00	19990000.00	2025-10-25 03:00:00+00	2025-10-25 07:00:00+00	2025-10-25 07:00:00+00	\N	\N	1	1	\N	\N	0.00
75	ORD-2025-H17	1	Nguyễn Huy Hoàng	0901234567	Quận 1, TP. Hồ Chí Minh	Đơn hàng kiểm tra cập nhật giá vốn COGS	DELIVERED	COD	PAID	3145000.00	\N	\N	\N	0.00	3145000.00	2025-11-28 03:00:00+00	2025-11-28 07:00:00+00	2025-11-28 07:00:00+00	\N	\N	1	1	\N	\N	0.00
76	ORD-2025-H19	5	Nguyễn Huy Hoàng	0912345678	123 Nguyễn Huệ, Q.1, TP.HCM	Giao giờ hành chính	DELIVERED	BANK_TRANSFER	PAID	29370000.00	\N	\N	\N	0.00	29370000.00	2025-01-18 03:00:00+00	2025-01-18 07:00:00+00	2025-01-18 07:00:00+00	\N	\N	3	3	\N	\N	0.00
77	ORD-2025-H20	7	Ngô Đức Huy	0938112233	45 Lê Lợi, Q.1, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	67170000.00	\N	\N	\N	0.00	67170000.00	2025-09-07 03:00:00+00	2025-09-07 07:00:00+00	2025-09-07 07:00:00+00	\N	\N	8	3	\N	\N	0.00
78	ORD-2025-H21	15	Nguyễn Thành Đức	0909445566	88 Võ Văn Tần, Q.3, TP.HCM	\N	DELIVERED	COD	PAID	28970000.00	\N	\N	\N	0.00	28970000.00	2025-09-16 03:00:00+00	2025-09-16 07:00:00+00	2025-09-16 07:00:00+00	\N	\N	3	8	\N	\N	0.00
79	ORD-2025-H22	16	Nguyễn Hồng Sơn	0977889900	22 Điện Biên Phủ, Bình Thạnh, TP.HCM	\N	DELIVERED	COD	PAID	46680000.00	\N	\N	\N	0.00	46680000.00	2025-04-15 03:00:00+00	2025-04-15 07:00:00+00	2025-04-15 07:00:00+00	\N	\N	8	1	\N	\N	0.00
80	ORD-2025-H23	17	Phùng Phú Tài	0966554433	19 Nguyễn Thị Minh Khai, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	32950000.00	\N	\N	\N	0.00	32950000.00	2025-06-22 03:00:00+00	2025-06-22 07:00:00+00	2025-06-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
81	ORD-2025-H24	5	Nguyễn Huy Hoàng	0912345678	123 Nguyễn Huệ, Q.1, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	37520000.00	\N	\N	\N	0.00	37520000.00	2025-05-25 03:00:00+00	2025-05-25 07:00:00+00	2025-05-25 07:00:00+00	\N	\N	8	1	\N	\N	0.00
82	ORD-2025-H25	7	Ngô Đức Huy	0938112233	45 Lê Lợi, Q.1, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	75360000.00	\N	\N	\N	0.00	75360000.00	2025-03-06 03:00:00+00	2025-03-06 07:00:00+00	2025-03-06 07:00:00+00	\N	\N	3	3	\N	\N	0.00
83	ORD-2025-H26	15	Nguyễn Thành Đức	0909445566	88 Võ Văn Tần, Q.3, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	85470000.00	\N	\N	\N	0.00	85470000.00	2025-07-08 03:00:00+00	2025-07-08 07:00:00+00	2025-07-08 07:00:00+00	\N	\N	8	1	\N	\N	0.00
84	ORD-2025-H27	16	Nguyễn Hồng Sơn	0977889900	22 Điện Biên Phủ, Bình Thạnh, TP.HCM	\N	DELIVERED	COD	PAID	62450000.00	\N	\N	\N	0.00	62450000.00	2025-06-05 03:00:00+00	2025-06-05 07:00:00+00	2025-06-05 07:00:00+00	\N	\N	3	1	\N	\N	0.00
85	ORD-2025-H28	17	Phùng Phú Tài	0966554433	19 Nguyễn Thị Minh Khai, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	48930000.00	\N	\N	\N	0.00	48930000.00	2025-05-18 03:00:00+00	2025-05-18 07:00:00+00	2025-05-18 07:00:00+00	\N	\N	8	8	\N	\N	0.00
86	ORD-2025-H29	5	Nguyễn Huy Hoàng	0912345678	123 Nguyễn Huệ, Q.1, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	41730000.00	\N	\N	\N	0.00	41730000.00	2025-12-18 03:00:00+00	2025-12-18 07:00:00+00	2025-12-18 07:00:00+00	\N	\N	3	1	\N	\N	0.00
87	ORD-2025-H30	7	Ngô Đức Huy	0938112233	45 Lê Lợi, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	24170000.00	\N	\N	\N	0.00	24170000.00	2025-02-24 03:00:00+00	2025-02-24 07:00:00+00	2025-02-24 07:00:00+00	\N	\N	8	3	\N	\N	0.00
88	ORD-2025-H31	15	Nguyễn Thành Đức	0909445566	88 Võ Văn Tần, Q.3, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	160050000.00	\N	\N	\N	0.00	160050000.00	2025-01-12 03:00:00+00	2025-01-12 07:00:00+00	2025-01-12 07:00:00+00	\N	\N	3	1	\N	\N	0.00
89	ORD-2025-H32	16	Nguyễn Hồng Sơn	0977889900	22 Điện Biên Phủ, Bình Thạnh, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	81540000.00	\N	\N	\N	0.00	81540000.00	2025-05-09 03:00:00+00	2025-05-09 07:00:00+00	2025-05-09 07:00:00+00	\N	\N	8	3	\N	\N	0.00
90	ORD-2025-H33	17	Phùng Phú Tài	0966554433	19 Nguyễn Thị Minh Khai, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	86450000.00	\N	\N	\N	0.00	86450000.00	2025-02-08 03:00:00+00	2025-02-08 07:00:00+00	2025-02-08 07:00:00+00	\N	\N	3	8	\N	\N	0.00
91	ORD-2025-H34	5	Nguyễn Huy Hoàng	0912345678	123 Nguyễn Huệ, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	65940000.00	\N	\N	\N	0.00	65940000.00	2025-02-16 03:00:00+00	2025-02-16 07:00:00+00	2025-02-16 07:00:00+00	\N	\N	8	1	\N	\N	0.00
92	ORD-2025-H35	7	Ngô Đức Huy	0938112233	45 Lê Lợi, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	35210000.00	\N	\N	\N	0.00	35210000.00	2025-03-14 03:00:00+00	2025-03-14 07:00:00+00	2025-03-14 07:00:00+00	\N	\N	3	8	\N	\N	0.00
93	ORD-2025-H36	15	Nguyễn Thành Đức	0909445566	88 Võ Văn Tần, Q.3, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	26430000.00	\N	\N	\N	0.00	26430000.00	2025-03-22 03:00:00+00	2025-03-22 07:00:00+00	2025-03-22 07:00:00+00	\N	\N	8	1	\N	\N	0.00
94	ORD-2025-H37	5	Nguyễn Huy Hoàng	0795419019	123 An Dương Vương, TP. Hồ Chí Minh	Đơn hàng Quý 4 - Màn hình LG UltraGear	DELIVERED	BANK_TRANSFER	PAID	19470000.00	\N	\N	\N	0.00	19470000.00	2025-11-16 03:00:00+00	2025-11-16 07:00:00+00	2025-11-16 07:00:00+00	\N	\N	8	8	\N	\N	0.00
95	ORD-2025-H38	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	Đơn hàng Quý 4 - iPhone Dou	DELIVERED	BANK_TRANSFER	PAID	129980000.00	\N	\N	\N	0.00	129980000.00	2025-04-07 03:00:00+00	2025-04-07 07:00:00+00	2025-04-07 07:00:00+00	\N	\N	3	8	\N	\N	0.00
96	ORD-2025-H39	5	Nguyễn Huy Hoàng	0795419019	123 An Dương Vương, TP. Hồ Chí Minh	Đơn hàng Quý 4 - Robot Xiaomi Dreame L10s Ultra	DELIVERED	BANK_TRANSFER	PAID	29980000.00	\N	\N	\N	0.00	29980000.00	2025-10-18 03:00:00+00	2025-10-18 07:00:00+00	2025-10-18 07:00:00+00	\N	\N	8	8	\N	\N	0.00
97	ORD-2025-H40	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	5690000.00	3	FLASHSALE10	Siêu Hội Mua Sắm - Giảm 10% (Tối đa 300K)	300000.00	5390000.00	2025-08-28 03:00:00+00	2025-08-28 07:00:00+00	2025-08-28 07:00:00+00	\N	\N	1	8	\N	\N	0.00
98	ORD-2025-H41	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	64990000.00	2	TECHSTORE100K	Ưu Đãi Công Nghệ - Giảm 100.000đ	100000.00	64890000.00	2025-11-08 03:00:00+00	2025-11-08 07:00:00+00	2025-11-08 07:00:00+00	\N	\N	1	1	\N	\N	0.00
99	ORD-2025-H42	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	57768000.00	4	VIPMEGA500K	Đặc Quyền Khách Hàng VIP - Giảm 500.000đ	500000.00	57268000.00	2025-06-14 03:00:00+00	2025-06-14 07:00:00+00	2025-06-14 07:00:00+00	\N	\N	1	8	\N	\N	0.00
100	ORD-2025-H55	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi	\N	DELIVERED	COD	PAID	5007200.00	\N	\N	\N	0.00	5007200.00	2025-12-08 03:00:00+00	2025-12-08 07:00:00+00	2025-12-08 07:00:00+00	\N	\N	1	8	\N	\N	0.00
101	ORD-2025-H56	\N	Phan Huy Cường	098765432	HQC Plaza, Phường Bình Đông	\N	DELIVERED	BANK_TRANSFER	PAID	39573600.00	\N	\N	\N	0.00	39573600.00	2025-07-17 03:00:00+00	2025-07-17 07:00:00+00	2025-07-17 07:00:00+00	\N	\N	1	3	\N	\N	0.00
102	ORD-2025-H57	17	Phùng Phú Tài	0987654321	273 An Dương Vương	\N	DELIVERED	BANK_TRANSFER	PAID	3723000.00	3	FLASHSALE10	Siêu Hội Mua Sắm - Giảm 10% (Tối đa 300K)	300000.00	3423000.00	2025-09-27 03:00:00+00	2025-09-27 07:00:00+00	2025-09-27 07:00:00+00	\N	\N	8	3	\N	\N	0.00
103	ORD-2025-H64	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi	\N	DELIVERED	BANK_TRANSFER	PAID	23490000.00	5	LAPTOPGAMING1TR	Chiến Game Thả Ga - Giảm 1.000.000đ Laptop	1000000.00	21790000.00	2025-09-23 03:00:00+00	2025-09-23 07:00:00+00	2025-09-23 07:00:00+00	\N	\N	1	1	37	Đặc Quyền Đơn Lớn Từ 15 Triệu - Giảm 700.000đ	700000.00
104	ORD-2025-H65	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	[VIETQR | MBBank - STK: 0372933562 - NGUYEN HONG SON]	DELIVERED	BANK_TRANSFER	PAID	13080000.00	2	TECHSTORE100K	Ưu Đãi Công Nghệ - Giảm 100.000đ	100000.00	12680000.00	2025-11-24 03:00:00+00	2025-11-24 07:00:00+00	2025-11-24 07:00:00+00	\N	\N	1	3	36	Ưu Đãi Đơn Hàng Từ 5 Triệu - Giảm 3% (Tối đa 300K)	300000.00
105	ORD-2025-H66	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	68970000.00	9	SINHNHATVIP20	Mừng Sinh Nhật Khách Hàng - Giảm 20%	500000.00	67770000.00	2025-12-12 03:00:00+00	2025-12-12 07:00:00+00	2025-12-12 07:00:00+00	\N	\N	1	3	37	Đặc Quyền Đơn Lớn Từ 15 Triệu - Giảm 700.000đ	700000.00
106	ORD-2024-H1	5	Nguyễn Văn Khách Hàng	0795419091	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	6291000.00	\N	\N	\N	0.00	6291000.00	2024-04-24 03:00:00+00	2024-04-24 07:00:00+00	2024-04-24 07:00:00+00	\N	\N	1	3	\N	\N	0.00
107	ORD-2024-H5	5	Nguyễn Huy Hoàng	0795419019	123 An Dương Vương, TP. Hồ Chí Minh	alo	DELIVERED	COD	PAID	7446000.00	\N	\N	\N	0.00	7446000.00	2024-02-27 03:00:00+00	2024-02-27 07:00:00+00	2024-02-27 07:00:00+00	\N	\N	8	1	\N	\N	0.00
108	ORD-2024-H7	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	đơn hàng số lượng lớn, gọi trước khi giao	DELIVERED	COD	PAID	60980000.00	\N	\N	\N	0.00	60980000.00	2024-10-09 03:00:00+00	2024-10-09 07:00:00+00	2024-10-09 07:00:00+00	\N	\N	3	3	\N	\N	0.00
109	ORD-2024-H12	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	gọi khi giao	DELIVERED	COD	PAID	21982000.00	1	CHAOBANMOI50K	Voucher Chào Bạn Mới - Giảm 50.000đ	50000.00	21932000.00	2024-07-25 03:00:00+00	2024-07-25 07:00:00+00	2024-07-25 07:00:00+00	\N	\N	3	8	\N	\N	0.00
110	ORD-2024-H13	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	2863200.00	\N	\N	\N	0.00	2863200.00	2024-01-25 03:00:00+00	2024-01-25 07:00:00+00	2024-01-25 07:00:00+00	\N	\N	3	8	\N	\N	0.00
111	ORD-2024-H14	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	45862000.00	6	GEARPRO15	Bàn Phím & Chuột Gear Pro - Giảm 15%	250000.00	45612000.00	2024-08-15 03:00:00+00	2024-08-15 07:00:00+00	2024-08-15 07:00:00+00	\N	\N	1	1	\N	\N	0.00
112	ORD-2024-H16	17	Phùng Phú Tài	0987654321	273, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	19990000.00	\N	\N	\N	0.00	19990000.00	2024-10-25 03:00:00+00	2024-10-25 07:00:00+00	2024-10-25 07:00:00+00	\N	\N	1	1	\N	\N	0.00
113	ORD-2024-H19	5	Nguyễn Huy Hoàng	0912345678	123 Nguyễn Huệ, Q.1, TP.HCM	Giao giờ hành chính	DELIVERED	BANK_TRANSFER	PAID	29370000.00	\N	\N	\N	0.00	29370000.00	2024-01-18 03:00:00+00	2024-01-18 07:00:00+00	2024-01-18 07:00:00+00	\N	\N	3	3	\N	\N	0.00
114	ORD-2024-H20	7	Ngô Đức Huy	0938112233	45 Lê Lợi, Q.1, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	67170000.00	\N	\N	\N	0.00	67170000.00	2024-09-07 03:00:00+00	2024-09-07 07:00:00+00	2024-09-07 07:00:00+00	\N	\N	8	3	\N	\N	0.00
115	ORD-2024-H21	15	Nguyễn Thành Đức	0909445566	88 Võ Văn Tần, Q.3, TP.HCM	\N	DELIVERED	COD	PAID	28970000.00	\N	\N	\N	0.00	28970000.00	2024-09-16 03:00:00+00	2024-09-16 07:00:00+00	2024-09-16 07:00:00+00	\N	\N	3	8	\N	\N	0.00
116	ORD-2024-H22	16	Nguyễn Hồng Sơn	0977889900	22 Điện Biên Phủ, Bình Thạnh, TP.HCM	\N	DELIVERED	COD	PAID	46680000.00	\N	\N	\N	0.00	46680000.00	2024-04-15 03:00:00+00	2024-04-15 07:00:00+00	2024-04-15 07:00:00+00	\N	\N	8	1	\N	\N	0.00
117	ORD-2024-H23	17	Phùng Phú Tài	0966554433	19 Nguyễn Thị Minh Khai, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	32950000.00	\N	\N	\N	0.00	32950000.00	2024-06-22 03:00:00+00	2024-06-22 07:00:00+00	2024-06-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
118	ORD-2024-H24	5	Nguyễn Huy Hoàng	0912345678	123 Nguyễn Huệ, Q.1, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	37520000.00	\N	\N	\N	0.00	37520000.00	2024-05-25 03:00:00+00	2024-05-25 07:00:00+00	2024-05-25 07:00:00+00	\N	\N	8	1	\N	\N	0.00
119	ORD-2024-H25	7	Ngô Đức Huy	0938112233	45 Lê Lợi, Q.1, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	75360000.00	\N	\N	\N	0.00	75360000.00	2024-03-06 03:00:00+00	2024-03-06 07:00:00+00	2024-03-06 07:00:00+00	\N	\N	3	3	\N	\N	0.00
120	ORD-2024-H26	15	Nguyễn Thành Đức	0909445566	88 Võ Văn Tần, Q.3, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	85470000.00	\N	\N	\N	0.00	85470000.00	2024-07-08 03:00:00+00	2024-07-08 07:00:00+00	2024-07-08 07:00:00+00	\N	\N	8	1	\N	\N	0.00
121	ORD-2024-H27	16	Nguyễn Hồng Sơn	0977889900	22 Điện Biên Phủ, Bình Thạnh, TP.HCM	\N	DELIVERED	COD	PAID	62450000.00	\N	\N	\N	0.00	62450000.00	2024-06-05 03:00:00+00	2024-06-05 07:00:00+00	2024-06-05 07:00:00+00	\N	\N	3	1	\N	\N	0.00
122	ORD-2024-H28	17	Phùng Phú Tài	0966554433	19 Nguyễn Thị Minh Khai, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	48930000.00	\N	\N	\N	0.00	48930000.00	2024-05-18 03:00:00+00	2024-05-18 07:00:00+00	2024-05-18 07:00:00+00	\N	\N	8	8	\N	\N	0.00
123	ORD-2024-H29	5	Nguyễn Huy Hoàng	0912345678	123 Nguyễn Huệ, Q.1, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	41730000.00	\N	\N	\N	0.00	41730000.00	2024-12-18 03:00:00+00	2024-12-18 07:00:00+00	2024-12-18 07:00:00+00	\N	\N	3	1	\N	\N	0.00
124	ORD-2024-H30	7	Ngô Đức Huy	0938112233	45 Lê Lợi, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	24170000.00	\N	\N	\N	0.00	24170000.00	2024-02-24 03:00:00+00	2024-02-24 07:00:00+00	2024-02-24 07:00:00+00	\N	\N	8	3	\N	\N	0.00
125	ORD-2024-H31	15	Nguyễn Thành Đức	0909445566	88 Võ Văn Tần, Q.3, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	160050000.00	\N	\N	\N	0.00	160050000.00	2024-01-12 03:00:00+00	2024-01-12 07:00:00+00	2024-01-12 07:00:00+00	\N	\N	3	1	\N	\N	0.00
126	ORD-2024-H32	16	Nguyễn Hồng Sơn	0977889900	22 Điện Biên Phủ, Bình Thạnh, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	81540000.00	\N	\N	\N	0.00	81540000.00	2024-05-09 03:00:00+00	2024-05-09 07:00:00+00	2024-05-09 07:00:00+00	\N	\N	8	3	\N	\N	0.00
127	ORD-2024-H33	17	Phùng Phú Tài	0966554433	19 Nguyễn Thị Minh Khai, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	86450000.00	\N	\N	\N	0.00	86450000.00	2024-02-08 03:00:00+00	2024-02-08 07:00:00+00	2024-02-08 07:00:00+00	\N	\N	3	8	\N	\N	0.00
128	ORD-2024-H34	5	Nguyễn Huy Hoàng	0912345678	123 Nguyễn Huệ, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	65940000.00	\N	\N	\N	0.00	65940000.00	2024-02-16 03:00:00+00	2024-02-16 07:00:00+00	2024-02-16 07:00:00+00	\N	\N	8	1	\N	\N	0.00
129	ORD-2024-H35	7	Ngô Đức Huy	0938112233	45 Lê Lợi, Q.1, TP.HCM	\N	DELIVERED	COD	PAID	35210000.00	\N	\N	\N	0.00	35210000.00	2024-03-14 03:00:00+00	2024-03-14 07:00:00+00	2024-03-14 07:00:00+00	\N	\N	3	8	\N	\N	0.00
130	ORD-2024-H36	15	Nguyễn Thành Đức	0909445566	88 Võ Văn Tần, Q.3, TP.HCM	\N	DELIVERED	BANK_TRANSFER	PAID	26430000.00	\N	\N	\N	0.00	26430000.00	2024-03-22 03:00:00+00	2024-03-22 07:00:00+00	2024-03-22 07:00:00+00	\N	\N	8	1	\N	\N	0.00
131	ORD-2024-H37	5	Nguyễn Huy Hoàng	0795419019	123 An Dương Vương, TP. Hồ Chí Minh	Đơn hàng Quý 4 - Màn hình LG UltraGear	DELIVERED	BANK_TRANSFER	PAID	19470000.00	\N	\N	\N	0.00	19470000.00	2024-11-16 03:00:00+00	2024-11-16 07:00:00+00	2024-11-16 07:00:00+00	\N	\N	8	8	\N	\N	0.00
132	ORD-2024-H38	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	Đơn hàng Quý 4 - iPhone Dou	DELIVERED	BANK_TRANSFER	PAID	129980000.00	\N	\N	\N	0.00	129980000.00	2024-04-07 03:00:00+00	2024-04-07 07:00:00+00	2024-04-07 07:00:00+00	\N	\N	3	8	\N	\N	0.00
133	ORD-2024-H39	5	Nguyễn Huy Hoàng	0795419019	123 An Dương Vương, TP. Hồ Chí Minh	Đơn hàng Quý 4 - Robot Xiaomi Dreame L10s Ultra	DELIVERED	BANK_TRANSFER	PAID	29980000.00	\N	\N	\N	0.00	29980000.00	2024-10-18 03:00:00+00	2024-10-18 07:00:00+00	2024-10-18 07:00:00+00	\N	\N	8	8	\N	\N	0.00
134	ORD-2024-H40	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	5690000.00	3	FLASHSALE10	Siêu Hội Mua Sắm - Giảm 10% (Tối đa 300K)	300000.00	5390000.00	2024-08-28 03:00:00+00	2024-08-28 07:00:00+00	2024-08-28 07:00:00+00	\N	\N	1	8	\N	\N	0.00
135	ORD-2024-H41	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	64990000.00	2	TECHSTORE100K	Ưu Đãi Công Nghệ - Giảm 100.000đ	100000.00	64890000.00	2024-11-08 03:00:00+00	2024-11-08 07:00:00+00	2024-11-08 07:00:00+00	\N	\N	1	1	\N	\N	0.00
136	ORD-2024-H42	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	57768000.00	4	VIPMEGA500K	Đặc Quyền Khách Hàng VIP - Giảm 500.000đ	500000.00	57268000.00	2024-06-14 03:00:00+00	2024-06-14 07:00:00+00	2024-06-14 07:00:00+00	\N	\N	1	8	\N	\N	0.00
137	ORD-2024-H55	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi	\N	DELIVERED	COD	PAID	5007200.00	\N	\N	\N	0.00	5007200.00	2024-12-08 03:00:00+00	2024-12-08 07:00:00+00	2024-12-08 07:00:00+00	\N	\N	1	8	\N	\N	0.00
138	ORD-2024-H56	\N	Phan Huy Cường	098765432	HQC Plaza, Phường Bình Đông	\N	DELIVERED	BANK_TRANSFER	PAID	39573600.00	\N	\N	\N	0.00	39573600.00	2024-07-17 03:00:00+00	2024-07-17 07:00:00+00	2024-07-17 07:00:00+00	\N	\N	1	3	\N	\N	0.00
139	ORD-2024-H64	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi	\N	DELIVERED	BANK_TRANSFER	PAID	23490000.00	5	LAPTOPGAMING1TR	Chiến Game Thả Ga - Giảm 1.000.000đ Laptop	1000000.00	21790000.00	2024-09-23 03:00:00+00	2024-09-23 07:00:00+00	2024-09-23 07:00:00+00	\N	\N	1	1	37	Đặc Quyền Đơn Lớn Từ 15 Triệu - Giảm 700.000đ	700000.00
140	ORD-2024-H65	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	[VIETQR | MBBank - STK: 0372933562 - NGUYEN HONG SON]	DELIVERED	BANK_TRANSFER	PAID	13080000.00	2	TECHSTORE100K	Ưu Đãi Công Nghệ - Giảm 100.000đ	100000.00	12680000.00	2024-11-24 03:00:00+00	2024-11-24 07:00:00+00	2024-11-24 07:00:00+00	\N	\N	1	3	36	Ưu Đãi Đơn Hàng Từ 5 Triệu - Giảm 3% (Tối đa 300K)	300000.00
141	ORD-2024-H66	5	Nguyễn Huy Hoàng	0795419019	123 Nguyễn Trãi, TP. Hồ Chí Minh	\N	DELIVERED	COD	PAID	68970000.00	9	SINHNHATVIP20	Mừng Sinh Nhật Khách Hàng - Giảm 20%	500000.00	67770000.00	2024-12-12 03:00:00+00	2024-12-12 07:00:00+00	2024-12-12 07:00:00+00	\N	\N	1	3	37	Đặc Quyền Đơn Lớn Từ 15 Triệu - Giảm 700.000đ	700000.00
142	ORD-2026-GAP-Q2	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn đồng bộ thống kê	DELIVERED	BANK_TRANSFER	PAID	21980000.00	\N	\N	\N	0.00	21980000.00	2026-06-19 03:00:00+00	2026-06-19 07:00:00+00	2026-06-19 07:00:00+00	\N	\N	8	8	\N	\N	0.00
143	ORD-2026-GAP-Q3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn đồng bộ thống kê	DELIVERED	BANK_TRANSFER	PAID	19650000.00	\N	\N	\N	0.00	19650000.00	2026-08-19 03:00:00+00	2026-08-19 07:00:00+00	2026-08-19 07:00:00+00	\N	\N	8	8	\N	\N	0.00
144	ORD-2026-GAP-Q4	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn đồng bộ thống kê	DELIVERED	BANK_TRANSFER	PAID	21930000.00	\N	\N	\N	0.00	21930000.00	2026-11-19 03:00:00+00	2026-11-19 07:00:00+00	2026-11-19 07:00:00+00	\N	\N	8	8	\N	\N	0.00
145	ORD-2025-GAP-Q2	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn đồng bộ thống kê	DELIVERED	BANK_TRANSFER	PAID	21980000.00	\N	\N	\N	0.00	21980000.00	2025-06-19 03:00:00+00	2025-06-19 07:00:00+00	2025-06-19 07:00:00+00	\N	\N	8	8	\N	\N	0.00
146	ORD-2025-GAP-Q3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn đồng bộ thống kê	DELIVERED	BANK_TRANSFER	PAID	19650000.00	\N	\N	\N	0.00	19650000.00	2025-08-19 03:00:00+00	2025-08-19 07:00:00+00	2025-08-19 07:00:00+00	\N	\N	8	8	\N	\N	0.00
147	ORD-2025-GAP-Q4	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn đồng bộ thống kê	DELIVERED	BANK_TRANSFER	PAID	21930000.00	\N	\N	\N	0.00	21930000.00	2025-11-19 03:00:00+00	2025-11-19 07:00:00+00	2025-11-19 07:00:00+00	\N	\N	8	8	\N	\N	0.00
148	ORD-2024-GAP-Q2	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn đồng bộ thống kê	DELIVERED	BANK_TRANSFER	PAID	21980000.00	\N	\N	\N	0.00	21980000.00	2024-06-19 03:00:00+00	2024-06-19 07:00:00+00	2024-06-19 07:00:00+00	\N	\N	8	8	\N	\N	0.00
149	ORD-2024-GAP-Q3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn đồng bộ thống kê	DELIVERED	BANK_TRANSFER	PAID	19650000.00	\N	\N	\N	0.00	19650000.00	2024-08-19 03:00:00+00	2024-08-19 07:00:00+00	2024-08-19 07:00:00+00	\N	\N	8	8	\N	\N	0.00
150	ORD-2024-GAP-Q4	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn đồng bộ thống kê	DELIVERED	BANK_TRANSFER	PAID	21930000.00	\N	\N	\N	0.00	21930000.00	2024-11-19 03:00:00+00	2024-11-19 07:00:00+00	2024-11-19 07:00:00+00	\N	\N	8	8	\N	\N	0.00
151	ORD-2024-M01-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	37570000.00	\N	\N	\N	0.00	37570000.00	2024-01-21 03:00:00+00	2024-01-21 07:00:00+00	2024-01-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
152	ORD-2024-M01-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	17980000.00	\N	\N	\N	0.00	17980000.00	2024-01-22 03:00:00+00	2024-01-22 07:00:00+00	2024-01-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
153	ORD-2024-M01-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8340000.00	\N	\N	\N	0.00	8340000.00	2024-01-23 03:00:00+00	2024-01-23 07:00:00+00	2024-01-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
154	ORD-2024-M02-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	31480000.00	\N	\N	\N	0.00	31480000.00	2024-02-21 03:00:00+00	2024-02-21 07:00:00+00	2024-02-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
155	ORD-2024-M02-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	3180000.00	\N	\N	\N	0.00	3180000.00	2024-02-22 03:00:00+00	2024-02-22 07:00:00+00	2024-02-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
156	ORD-2024-M02-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	70680000.00	\N	\N	\N	0.00	70680000.00	2024-02-23 03:00:00+00	2024-02-23 07:00:00+00	2024-02-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
157	ORD-2024-M03-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	23680000.00	\N	\N	\N	0.00	23680000.00	2024-03-21 03:00:00+00	2024-03-21 07:00:00+00	2024-03-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
158	ORD-2024-M03-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	17980000.00	\N	\N	\N	0.00	17980000.00	2024-03-22 03:00:00+00	2024-03-22 07:00:00+00	2024-03-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
159	ORD-2024-M03-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	79980000.00	\N	\N	\N	0.00	79980000.00	2024-03-23 03:00:00+00	2024-03-23 07:00:00+00	2024-03-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
160	ORD-2024-M04-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	31770000.00	\N	\N	\N	0.00	31770000.00	2024-04-21 03:00:00+00	2024-04-21 07:00:00+00	2024-04-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
161	ORD-2024-M04-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	28470000.00	\N	\N	\N	0.00	28470000.00	2024-04-22 03:00:00+00	2024-04-22 07:00:00+00	2024-04-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
162	ORD-2024-M04-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	9670000.00	\N	\N	\N	0.00	9670000.00	2024-04-23 03:00:00+00	2024-04-23 07:00:00+00	2024-04-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
163	ORD-2024-M05-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	32480000.00	\N	\N	\N	0.00	32480000.00	2024-05-21 03:00:00+00	2024-05-21 07:00:00+00	2024-05-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
164	ORD-2024-M05-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8080000.00	\N	\N	\N	0.00	8080000.00	2024-05-22 03:00:00+00	2024-05-22 07:00:00+00	2024-05-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
165	ORD-2024-M05-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	66840000.00	\N	\N	\N	0.00	66840000.00	2024-05-23 03:00:00+00	2024-05-23 07:00:00+00	2024-05-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
166	ORD-2024-M06-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	92170000.00	\N	\N	\N	0.00	92170000.00	2024-06-21 03:00:00+00	2024-06-21 07:00:00+00	2024-06-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
167	ORD-2024-M06-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	12680000.00	\N	\N	\N	0.00	12680000.00	2024-06-22 03:00:00+00	2024-06-22 07:00:00+00	2024-06-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
168	ORD-2024-M06-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	2940000.00	\N	\N	\N	0.00	2940000.00	2024-06-23 03:00:00+00	2024-06-23 07:00:00+00	2024-06-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
169	ORD-2024-M07-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	31770000.00	\N	\N	\N	0.00	31770000.00	2024-07-21 03:00:00+00	2024-07-21 07:00:00+00	2024-07-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
170	ORD-2024-M07-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	13830000.00	\N	\N	\N	0.00	13830000.00	2024-07-22 03:00:00+00	2024-07-22 07:00:00+00	2024-07-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
171	ORD-2024-M07-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8680000.00	\N	\N	\N	0.00	8680000.00	2024-07-23 03:00:00+00	2024-07-23 07:00:00+00	2024-07-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
172	ORD-2024-M08-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	23680000.00	\N	\N	\N	0.00	23680000.00	2024-08-21 03:00:00+00	2024-08-21 07:00:00+00	2024-08-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
173	ORD-2024-M08-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8080000.00	\N	\N	\N	0.00	8080000.00	2024-08-22 03:00:00+00	2024-08-22 07:00:00+00	2024-08-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
174	ORD-2024-M08-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	79980000.00	\N	\N	\N	0.00	79980000.00	2024-08-23 03:00:00+00	2024-08-23 07:00:00+00	2024-08-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
175	ORD-2024-M09-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	26170000.00	\N	\N	\N	0.00	26170000.00	2024-09-21 03:00:00+00	2024-09-21 07:00:00+00	2024-09-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
176	ORD-2024-M09-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8530000.00	\N	\N	\N	0.00	8530000.00	2024-09-22 03:00:00+00	2024-09-22 07:00:00+00	2024-09-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
177	ORD-2024-M09-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	21480000.00	\N	\N	\N	0.00	21480000.00	2024-09-23 03:00:00+00	2024-09-23 07:00:00+00	2024-09-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
178	ORD-2024-M10-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	78760000.00	\N	\N	\N	0.00	78760000.00	2024-10-21 03:00:00+00	2024-10-21 07:00:00+00	2024-10-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
179	ORD-2024-M10-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	15330000.00	\N	\N	\N	0.00	15330000.00	2024-10-22 03:00:00+00	2024-10-22 07:00:00+00	2024-10-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
180	ORD-2024-M10-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	9670000.00	\N	\N	\N	0.00	9670000.00	2024-10-23 03:00:00+00	2024-10-23 07:00:00+00	2024-10-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
181	ORD-2024-M11-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	50970000.00	\N	\N	\N	0.00	50970000.00	2024-11-21 03:00:00+00	2024-11-21 07:00:00+00	2024-11-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
182	ORD-2024-M11-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	23680000.00	\N	\N	\N	0.00	23680000.00	2024-11-22 03:00:00+00	2024-11-22 07:00:00+00	2024-11-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
183	ORD-2024-M11-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	7540000.00	\N	\N	\N	0.00	7540000.00	2024-11-23 03:00:00+00	2024-11-23 07:00:00+00	2024-11-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
184	ORD-2024-M12-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	38970000.00	\N	\N	\N	0.00	38970000.00	2024-12-21 03:00:00+00	2024-12-21 07:00:00+00	2024-12-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
185	ORD-2024-M12-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	14470000.00	\N	\N	\N	0.00	14470000.00	2024-12-22 03:00:00+00	2024-12-22 07:00:00+00	2024-12-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
186	ORD-2024-M12-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	67930000.00	\N	\N	\N	0.00	67930000.00	2024-12-23 03:00:00+00	2024-12-23 07:00:00+00	2024-12-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
187	ORD-2025-M01-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	37570000.00	\N	\N	\N	0.00	37570000.00	2025-01-21 03:00:00+00	2025-01-21 07:00:00+00	2025-01-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
188	ORD-2025-M01-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	17980000.00	\N	\N	\N	0.00	17980000.00	2025-01-22 03:00:00+00	2025-01-22 07:00:00+00	2025-01-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
189	ORD-2025-M01-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8340000.00	\N	\N	\N	0.00	8340000.00	2025-01-23 03:00:00+00	2025-01-23 07:00:00+00	2025-01-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
190	ORD-2025-M02-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	31480000.00	\N	\N	\N	0.00	31480000.00	2025-02-21 03:00:00+00	2025-02-21 07:00:00+00	2025-02-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
191	ORD-2025-M02-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	3180000.00	\N	\N	\N	0.00	3180000.00	2025-02-22 03:00:00+00	2025-02-22 07:00:00+00	2025-02-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
192	ORD-2025-M02-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	70680000.00	\N	\N	\N	0.00	70680000.00	2025-02-23 03:00:00+00	2025-02-23 07:00:00+00	2025-02-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
193	ORD-2025-M03-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	23680000.00	\N	\N	\N	0.00	23680000.00	2025-03-21 03:00:00+00	2025-03-21 07:00:00+00	2025-03-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
194	ORD-2025-M03-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	17980000.00	\N	\N	\N	0.00	17980000.00	2025-03-22 03:00:00+00	2025-03-22 07:00:00+00	2025-03-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
195	ORD-2025-M03-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	79980000.00	\N	\N	\N	0.00	79980000.00	2025-03-23 03:00:00+00	2025-03-23 07:00:00+00	2025-03-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
196	ORD-2025-M04-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	31770000.00	\N	\N	\N	0.00	31770000.00	2025-04-21 03:00:00+00	2025-04-21 07:00:00+00	2025-04-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
197	ORD-2025-M04-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	28470000.00	\N	\N	\N	0.00	28470000.00	2025-04-22 03:00:00+00	2025-04-22 07:00:00+00	2025-04-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
198	ORD-2025-M04-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	9670000.00	\N	\N	\N	0.00	9670000.00	2025-04-23 03:00:00+00	2025-04-23 07:00:00+00	2025-04-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
199	ORD-2025-M05-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	32480000.00	\N	\N	\N	0.00	32480000.00	2025-05-21 03:00:00+00	2025-05-21 07:00:00+00	2025-05-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
200	ORD-2025-M05-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8080000.00	\N	\N	\N	0.00	8080000.00	2025-05-22 03:00:00+00	2025-05-22 07:00:00+00	2025-05-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
201	ORD-2025-M05-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	66840000.00	\N	\N	\N	0.00	66840000.00	2025-05-23 03:00:00+00	2025-05-23 07:00:00+00	2025-05-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
202	ORD-2025-M06-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	92170000.00	\N	\N	\N	0.00	92170000.00	2025-06-21 03:00:00+00	2025-06-21 07:00:00+00	2025-06-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
203	ORD-2025-M06-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	12680000.00	\N	\N	\N	0.00	12680000.00	2025-06-22 03:00:00+00	2025-06-22 07:00:00+00	2025-06-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
204	ORD-2025-M06-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	2940000.00	\N	\N	\N	0.00	2940000.00	2025-06-23 03:00:00+00	2025-06-23 07:00:00+00	2025-06-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
205	ORD-2025-M07-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	31770000.00	\N	\N	\N	0.00	31770000.00	2025-07-21 03:00:00+00	2025-07-21 07:00:00+00	2025-07-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
206	ORD-2025-M07-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	13830000.00	\N	\N	\N	0.00	13830000.00	2025-07-22 03:00:00+00	2025-07-22 07:00:00+00	2025-07-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
207	ORD-2025-M07-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8680000.00	\N	\N	\N	0.00	8680000.00	2025-07-23 03:00:00+00	2025-07-23 07:00:00+00	2025-07-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
208	ORD-2025-M08-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	23680000.00	\N	\N	\N	0.00	23680000.00	2025-08-21 03:00:00+00	2025-08-21 07:00:00+00	2025-08-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
209	ORD-2025-M08-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8080000.00	\N	\N	\N	0.00	8080000.00	2025-08-22 03:00:00+00	2025-08-22 07:00:00+00	2025-08-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
210	ORD-2025-M08-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	79980000.00	\N	\N	\N	0.00	79980000.00	2025-08-23 03:00:00+00	2025-08-23 07:00:00+00	2025-08-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
211	ORD-2025-M09-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	28170000.00	\N	\N	\N	0.00	28170000.00	2025-09-21 03:00:00+00	2025-09-21 07:00:00+00	2025-09-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
212	ORD-2025-M09-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8340000.00	\N	\N	\N	0.00	8340000.00	2025-09-22 03:00:00+00	2025-09-22 07:00:00+00	2025-09-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
213	ORD-2025-M09-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	17480000.00	\N	\N	\N	0.00	17480000.00	2025-09-23 03:00:00+00	2025-09-23 07:00:00+00	2025-09-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
214	ORD-2025-M10-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	20470000.00	\N	\N	\N	0.00	20470000.00	2025-10-21 03:00:00+00	2025-10-21 07:00:00+00	2025-10-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
215	ORD-2025-M10-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	9330000.00	\N	\N	\N	0.00	9330000.00	2025-10-22 03:00:00+00	2025-10-22 07:00:00+00	2025-10-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
216	ORD-2025-M10-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	68270000.00	\N	\N	\N	0.00	68270000.00	2025-10-23 03:00:00+00	2025-10-23 07:00:00+00	2025-10-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
217	ORD-2025-M11-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	27180000.00	\N	\N	\N	0.00	27180000.00	2025-11-21 03:00:00+00	2025-11-21 07:00:00+00	2025-11-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
218	ORD-2025-M11-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	27180000.00	\N	\N	\N	0.00	27180000.00	2025-11-22 03:00:00+00	2025-11-22 07:00:00+00	2025-11-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
219	ORD-2025-M11-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	25980000.00	\N	\N	\N	0.00	25980000.00	2025-11-23 03:00:00+00	2025-11-23 07:00:00+00	2025-11-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
220	ORD-2025-M12-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	38970000.00	\N	\N	\N	0.00	38970000.00	2025-12-21 03:00:00+00	2025-12-21 07:00:00+00	2025-12-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
221	ORD-2025-M12-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	14470000.00	\N	\N	\N	0.00	14470000.00	2025-12-22 03:00:00+00	2025-12-22 07:00:00+00	2025-12-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
222	ORD-2025-M12-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	67930000.00	\N	\N	\N	0.00	67930000.00	2025-12-23 03:00:00+00	2025-12-23 07:00:00+00	2025-12-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
223	ORD-2026-M01-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	37570000.00	\N	\N	\N	0.00	37570000.00	2026-01-21 03:00:00+00	2026-01-21 07:00:00+00	2026-01-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
224	ORD-2026-M01-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	17980000.00	\N	\N	\N	0.00	17980000.00	2026-01-22 03:00:00+00	2026-01-22 07:00:00+00	2026-01-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
225	ORD-2026-M01-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8340000.00	\N	\N	\N	0.00	8340000.00	2026-01-23 03:00:00+00	2026-01-23 07:00:00+00	2026-01-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
226	ORD-2026-M02-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	31480000.00	\N	\N	\N	0.00	31480000.00	2026-02-21 03:00:00+00	2026-02-21 07:00:00+00	2026-02-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
227	ORD-2026-M02-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	3180000.00	\N	\N	\N	0.00	3180000.00	2026-02-22 03:00:00+00	2026-02-22 07:00:00+00	2026-02-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
228	ORD-2026-M02-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	70680000.00	\N	\N	\N	0.00	70680000.00	2026-02-23 03:00:00+00	2026-02-23 07:00:00+00	2026-02-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
229	ORD-2026-M03-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	23680000.00	\N	\N	\N	0.00	23680000.00	2026-03-21 03:00:00+00	2026-03-21 07:00:00+00	2026-03-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
230	ORD-2026-M03-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	17980000.00	\N	\N	\N	0.00	17980000.00	2026-03-22 03:00:00+00	2026-03-22 07:00:00+00	2026-03-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
231	ORD-2026-M03-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	79980000.00	\N	\N	\N	0.00	79980000.00	2026-03-23 03:00:00+00	2026-03-23 07:00:00+00	2026-03-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
232	ORD-2026-M04-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	31770000.00	\N	\N	\N	0.00	31770000.00	2026-04-21 03:00:00+00	2026-04-21 07:00:00+00	2026-04-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
233	ORD-2026-M04-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	28470000.00	\N	\N	\N	0.00	28470000.00	2026-04-22 03:00:00+00	2026-04-22 07:00:00+00	2026-04-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
234	ORD-2026-M04-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	9670000.00	\N	\N	\N	0.00	9670000.00	2026-04-23 03:00:00+00	2026-04-23 07:00:00+00	2026-04-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
235	ORD-2026-M05-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	32480000.00	\N	\N	\N	0.00	32480000.00	2026-05-21 03:00:00+00	2026-05-21 07:00:00+00	2026-05-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
236	ORD-2026-M05-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8080000.00	\N	\N	\N	0.00	8080000.00	2026-05-22 03:00:00+00	2026-05-22 07:00:00+00	2026-05-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
237	ORD-2026-M05-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	66840000.00	\N	\N	\N	0.00	66840000.00	2026-05-23 03:00:00+00	2026-05-23 07:00:00+00	2026-05-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
238	ORD-2026-M06-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	27180000.00	\N	\N	\N	0.00	27180000.00	2026-06-21 03:00:00+00	2026-06-21 07:00:00+00	2026-06-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
239	ORD-2026-M06-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	12680000.00	\N	\N	\N	0.00	12680000.00	2026-06-22 03:00:00+00	2026-06-22 07:00:00+00	2026-06-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
240	ORD-2026-M06-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	66840000.00	\N	\N	\N	0.00	66840000.00	2026-06-23 03:00:00+00	2026-06-23 07:00:00+00	2026-06-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
241	ORD-2026-M07-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	31770000.00	\N	\N	\N	0.00	31770000.00	2026-07-21 03:00:00+00	2026-07-21 07:00:00+00	2026-07-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
242	ORD-2026-M07-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	13830000.00	\N	\N	\N	0.00	13830000.00	2026-07-22 03:00:00+00	2026-07-22 07:00:00+00	2026-07-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
243	ORD-2026-M07-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8680000.00	\N	\N	\N	0.00	8680000.00	2026-07-23 03:00:00+00	2026-07-23 07:00:00+00	2026-07-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
244	ORD-2026-M08-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	23680000.00	\N	\N	\N	0.00	23680000.00	2026-08-21 03:00:00+00	2026-08-21 07:00:00+00	2026-08-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
245	ORD-2026-M08-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8080000.00	\N	\N	\N	0.00	8080000.00	2026-08-22 03:00:00+00	2026-08-22 07:00:00+00	2026-08-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
246	ORD-2026-M08-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	79980000.00	\N	\N	\N	0.00	79980000.00	2026-08-23 03:00:00+00	2026-08-23 07:00:00+00	2026-08-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
247	ORD-2026-M09-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	28170000.00	\N	\N	\N	0.00	28170000.00	2026-09-21 03:00:00+00	2026-09-21 07:00:00+00	2026-09-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
248	ORD-2026-M09-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	8340000.00	\N	\N	\N	0.00	8340000.00	2026-09-22 03:00:00+00	2026-09-22 07:00:00+00	2026-09-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
249	ORD-2026-M09-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	17480000.00	\N	\N	\N	0.00	17480000.00	2026-09-23 03:00:00+00	2026-09-23 07:00:00+00	2026-09-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
250	ORD-2026-M10-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	20470000.00	\N	\N	\N	0.00	20470000.00	2026-10-21 03:00:00+00	2026-10-21 07:00:00+00	2026-10-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
251	ORD-2026-M10-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	9330000.00	\N	\N	\N	0.00	9330000.00	2026-10-22 03:00:00+00	2026-10-22 07:00:00+00	2026-10-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
252	ORD-2026-M10-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	68270000.00	\N	\N	\N	0.00	68270000.00	2026-10-23 03:00:00+00	2026-10-23 07:00:00+00	2026-10-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
253	ORD-2026-M11-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	27180000.00	\N	\N	\N	0.00	27180000.00	2026-11-21 03:00:00+00	2026-11-21 07:00:00+00	2026-11-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
254	ORD-2026-M11-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	27180000.00	\N	\N	\N	0.00	27180000.00	2026-11-22 03:00:00+00	2026-11-22 07:00:00+00	2026-11-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
255	ORD-2026-M11-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	25980000.00	\N	\N	\N	0.00	25980000.00	2026-11-23 03:00:00+00	2026-11-23 07:00:00+00	2026-11-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
256	ORD-2026-M12-S1	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	38970000.00	\N	\N	\N	0.00	38970000.00	2026-12-21 03:00:00+00	2026-12-21 07:00:00+00	2026-12-21 07:00:00+00	\N	\N	1	1	\N	\N	0.00
257	ORD-2026-M12-S3	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	14470000.00	\N	\N	\N	0.00	14470000.00	2026-12-22 03:00:00+00	2026-12-22 07:00:00+00	2026-12-22 07:00:00+00	\N	\N	3	3	\N	\N	0.00
258	ORD-2026-M12-S8	5	Nguyễn Huy Hoàng	0795419019	TP. Hồ Chí Minh	Đơn phân bổ đồng đều theo tháng	DELIVERED	BANK_TRANSFER	PAID	67930000.00	\N	\N	\N	0.00	67930000.00	2026-12-23 03:00:00+00	2026-12-23 07:00:00+00	2026-12-23 07:00:00+00	\N	\N	8	8	\N	\N	0.00
\.


--
-- Data for Name: permissions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.permissions (permission_id, permission_name, module, description) FROM stdin;
Products.View	Xem sản phẩm	Quản lý sản phẩm	Xem danh sách và chi tiết sản phẩm, biến thể
Products.Create	Thêm sản phẩm	Quản lý sản phẩm	Tạo mới sản phẩm và các biến thể
Products.Update	Sửa sản phẩm	Quản lý sản phẩm	Cập nhật thông tin, giá bán, tồn kho sản phẩm
Products.Delete	Xóa sản phẩm	Quản lý sản phẩm	Xóa hoặc vô hiệu hóa sản phẩm
Suppliers.View	Xem nhà cung cấp	Quản lý nhà cung cấp	Xem danh sách và chi tiết nhà cung cấp
Suppliers.Create	Thêm nhà cung cấp	Quản lý nhà cung cấp	Tạo thông tin nhà cung cấp mới
Suppliers.Update	Sửa nhà cung cấp	Quản lý nhà cung cấp	Cập nhật thông tin nhà cung cấp
Suppliers.Delete	Xóa nhà cung cấp	Quản lý nhà cung cấp	Xóa nhà cung cấp (xóa mềm)
PurchaseOrders.View	Xem đơn nhập hàng	Quản lý nhập hàng	Xem danh sách phiếu nhập kho từ nhà cung cấp
PurchaseOrders.Create	Tạo đơn nhập hàng	Quản lý nhập hàng	Lập phiếu nhập hàng mới và chi tiết sản phẩm nhập
PurchaseOrders.Update	Cập nhật đơn nhập hàng	Quản lý nhập hàng	Cập nhật trạng thái phiếu nhập kho (Hoàn tất, hủy...)
Employees.Lock	Khóa / Mở khóa nhân viên	Quản lý nhân viên	Khóa hoặc mở khóa tài khoản nhân viên
Roles.View	Xem vai trò	Phân quyền hệ thống	Xem danh sách vai trò và quyền hạn
Roles.Create	Tạo vai trò	Phân quyền hệ thống	Tạo vai trò mới và phân quyền
Roles.Update	Sửa vai trò	Phân quyền hệ thống	Chỉnh sửa tên vai trò và danh sách quyền
Roles.Delete	Xóa vai trò	Phân quyền hệ thống	Xóa vai trò tùy chỉnh
Customers.View	Xem khách hàng	Quản lý khách hàng	Xem danh sách và hồ sơ khách hàng
Customers.Lock	Khóa / Mở khóa khách hàng	Quản lý khách hàng	Khóa hoặc mở khóa tài khoản khách hàng
Employees.View	Xem nhân viên	Quản lý nhân viên	Xem danh sách và hồ sơ nhân sự nội bộ
Employees.Create	Tạo tài khoản nhân viên	Quản lý nhân viên	Tạo tài khoản nhân viên mới
Employees.Update	Sửa nhân viên	Quản lý nhân viên	Cập nhật thông tin nhân sự
Employees.AssignRoles	Phân vai trò nhân viên	Quản lý nhân viên	Gán vai trò và phân quyền nhân sự
Categories.View	Xem danh mục	Quản lý loại sản phẩm	Xem danh sách và thông tin chi tiết danh mục sản phẩm
Categories.Create	Thêm danh mục	Quản lý loại sản phẩm	Tạo danh mục sản phẩm mới
Categories.Update	Sửa danh mục	Quản lý loại sản phẩm	Chỉnh sửa thông tin danh mục sản phẩm
Invoices.View	Xem hóa đơn	Quản lý hóa đơn	Xem danh sách và chi tiết hóa đơn thanh toán
Orders.View	Xem đơn bán hàng	Quản lý đơn hàng	Xem tất cả đơn hàng của khách hàng
Orders.Cancel	Hủy đơn hàng	Quản lý đơn hàng	Hủy đơn hàng của khách hàng
Promotions.View	Xem khuyến mãi	Quản lý khuyến mãi	Xem danh sách chiến dịch khuyến mãi
Promotions.Create	Tạo khuyến mãi	Quản lý khuyến mãi	Tạo chương trình khuyến mãi mới
Promotions.Update	Sửa khuyến mãi	Quản lý khuyến mãi	Cập nhật chương trình khuyến mãi
Promotions.Delete	Xóa khuyến mãi	Quản lý khuyến mãi	Xóa chương trình khuyến mãi
Surveys.View	Xem khảo sát	Khảo sát & CRM	Xem danh sách bảng khảo sát và kết quả trả lời
Surveys.Create	Tạo khảo sát	Khảo sát & CRM	Tạo chiến dịch khảo sát và câu hỏi
Surveys.Update	Sửa khảo sát	Khảo sát & CRM	Cập nhật thông tin và trạng thái khảo sát
Surveys.Delete	Xóa khảo sát	Khảo sát & CRM	Xóa chiến dịch khảo sát
Surveys.Assign	Giao khảo sát	Khảo sát & CRM	Gán khảo sát cho khách hàng mục tiêu
Users.View	Xem người dùng	Quản lý tài khoản	Xem danh sách tài khoản khách hàng và nhân viên
Users.Create	Tạo tài khoản	Quản lý tài khoản	Tạo tài khoản nhân viên mới
Users.Update	Sửa người dùng	Quản lý tài khoản	Cập nhật thông tin tài khoản người dùng
Users.Lock	Khóa / Mở khóa	Quản lý tài khoản	Khóa hoặc mở khóa tài khoản người dùng
Users.AssignRoles	Gán vai trò	Quản lý tài khoản	Phân vai trò cho tài khoản
Reviews.View	Xem đánh giá	Quản lý đánh giá	Xem danh sách và chi tiết đánh giá của khách hàng
Reviews.Reply	Phản hồi đánh giá	Quản lý đánh giá	Phản hồi bình luận đánh giá của khách hàng
Reviews.Hide	Ẩn / Hiện đánh giá	Quản lý đánh giá	Ẩn hoặc khôi phục hiển thị đánh giá vi phạm
Reviews.Delete	Xóa đánh giá	Quản lý đánh giá	Xóa hoàn toàn đánh giá khỏi hệ thống
Customers.Create	Thêm khách hàng	Quản lý khách hàng	Tạo mới tài khoản khách hàng
Customers.Update	Sửa khách hàng	Quản lý khách hàng	Cập nhật thông tin khách hàng
Vouchers.View	Xem voucher	Quản lý voucher	Xem danh sách mã giảm giá / voucher
Vouchers.Create	Tạo voucher	Quản lý voucher	Tạo mã giảm giá mới
Vouchers.Update	Sửa voucher	Quản lý voucher	Cập nhật thông tin mã giảm giá
Vouchers.Delete	Xóa voucher	Quản lý voucher	Xóa mã giảm giá
Vouchers.Assign	Tặng voucher	Quản lý voucher	Phát voucher cho khách hàng
Categories.Delete	Xóa danh mục	Quản lý loại sản phẩm	Xóa danh mục sản phẩm khỏi hệ thống
Orders.UpdateStatus	Cập nhật đơn hàng	Quản lý đơn hàng	Chuyển trạng thái đơn hàng (Đã xác nhận, Đang vận chuyển, Đã giao hàng...)
Orders.Create	Tạo đơn bán hàng	Quản lý đơn hàng	Lên đơn hàng mới cho khách hàng (khách có tài khoản hoặc khách vãng lai)
\.


--
-- Data for Name: product_promotion_variants; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.product_promotion_variants (product_promotion_id, variant_id) FROM stdin;
1	4
1	5
1	11
2	1
2	2
2	3
3	6
3	7
3	9
3	10
4	12
4	13
5	14
5	15
5	16
6	8
7	1
7	2
8	4
8	5
8	1
8	19
6	11
6	19
9	17
10	20
10	21
\.


--
-- Data for Name: product_promotions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.product_promotions (product_promotion_id, name, description, discount_type, discount_value, is_active, created_at, campaign_id) FROM stdin;
9	Ưu Đãi Smart Home Cuối Năm - Giảm 15%	Giảm trực tiếp 15% cho đèn bàn thông minh Xiaomi Yeelight Pro.	PERCENTAGE	15.00	t	2026-12-14 06:51:37.234829+00	2
10	Đón Giáng Sinh cùng iPhone Dou - Giảm 2.000.000đ	Giảm thẳng 2.000.000đ cho các phiên bản iPhone Dou dịp lễ hội.	FIXED_AMOUNT	2000000.00	t	2026-12-14 06:51:37.234829+00	2
6	Đổi Mới Không Gian Sống SmartHome - Giảm 12%	Ưu đãi 12% cho robot hút bụi lau nhà Xiaomi Dreame L10s Ultra và đèn học thông minh Yeelight Pro.	PERCENTAGE	12.00	t	2026-10-18 15:13:30.91039+00	1
7	Mùa Tựu Trường Back to School - Giảm 2.000.000đ Laptop	Hỗ trợ học sinh, sinh viên và lập trình viên mua laptop cao cấp Asus Zenbook 14 OLED tiết kiệm ngay 2 triệu đồng.	FIXED_AMOUNT	2000000.00	t	2026-10-18 15:13:30.946207+00	1
5	Bứt Phá Năng Lượng - Giảm 20% Cáp Sạc & Pin Anker	Giảm sâu 20% cho các dòng củ sạc nhanh công nghệ GaN Anker Prime 67W và trạm pin dự phòng Anker 737 140W.	PERCENTAGE	20.00	t	2026-10-18 15:13:30.878105+00	1
1	Lễ Hội Âm Thanh Đỉnh Cao - Giảm 10%	Ưu đãi giảm giá 10% trực tiếp cho các dòng tai nghe chống ồn Sony WH-1000XM5 và Apple AirPods Pro 2 chính hãng.	PERCENTAGE	10.00	t	2026-10-18 15:13:30.657334+00	1
3	Combo Phụ Kiện Lập Trình & Gear - Giảm 15%	Giảm 15% khi mua Chuột công thái học Logitech MX Master 3S hoặc Bàn phím cơ FL-Esports GP75.	PERCENTAGE	15.00	t	2026-10-18 15:13:30.814738+00	1
4	Tuần Lễ Màn Hình Đồ Họa & Gaming - Giảm 800.000đ	Giảm trực tiếp 800.000đ khi mua màn hình đồ họa chuyên nghiệp Dell UltraSharp U2724D hoặc màn hình gaming LG UltraGear 27GR75Q.	FIXED_AMOUNT	800000.00	t	2026-10-18 15:13:30.846738+00	1
2	Siêu Sale Laptop Đồ Họa & Gaming - Giảm 1.500.000đ	Khuyến mãi giảm ngay 1,500,000đ khi đặt mua Laptop Asus Zenbook 14 OLED hoặc Acer Nitro V 15.	FIXED_AMOUNT	1500000.00	t	2026-10-18 15:13:30.781046+00	1
8	Giờ Vàng Thính Giác Sony - Giảm 1.000.000đ	Giảm sốc 1,000,000đ trong khung giờ vàng cho tai nghe chống ồn Sony WH-1000XM5.	FIXED_AMOUNT	1000000.00	t	2026-10-18 15:13:30.977264+00	1
\.


--
-- Data for Name: product_variants; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.product_variants (variant_id, product_id, variant_name, price, stock_quantity, image_url, attributes, created_at, is_active, cost_price) FROM stdin;
16	11	24,000mAh (140W Max)	2490000	20	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/g/r/group_561_10__6.png	{"Dung lượng": "24,000mAh (140W Max)"}	2026-01-11 00:00:00+00	t	1800000
14	10	Đen	1090000	65	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/c/u/cu-sac-anker-nano-45w-a121d-ip18_2__1.png	{"Màu sắc": "Đen"}	2026-01-10 00:00:00+00	t	820000
1	1	Ultra 7 - 16GB / 512GB - Xanh Ponder Blue	24990000	20	https://cdn2.fptshop.com.vn/unsafe/1920x0/filters:format(webp):quality(75)/2024_1_29_638421333819450310_asus-zenbook-14-oled-ux3405ma-pp152w-ultra-7-155h-xanh-1.jpg	{"Màu sắc": "Xanh Ponder Blue", "Cấu hình (RAM/SSD)": "Ultra 7 - 16GB / 512GB"}	2026-01-01 00:00:00+00	t	18740000
5	3	Đỏ mận	6990000	34	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/p/l/plum.png	{"Màu sắc": "Đỏ mận"}	2026-01-01 00:00:00+00	t	5240000
6	4	Gateron Pro Yellow - Polar Night	1850000	43	https://down-vn.img.susercontent.com/file/vn-11134201-23030-kan8qr4k0fov0f.webp	{"Switch": "Gateron Pro Yellow", "Màu sắc": "Polar Night"}	2026-01-01 00:00:00+00	t	1200000
20	14	Trắng ánh sao - 1TB	64990000	15	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	{"Màu sắc": "Trắng ánh sao", "Dung lượng": "1TB"}	2026-10-22 13:03:35.72043+00	t	48740000
7	4	Kailh Box Jellyfish - Taro Purple	2190000	16	https://down-vn.img.susercontent.com/file/vn-11134201-23030-n5t61r4k0fovca.webp	{"Switch": "Kailh Box Jellyfish", "Màu sắc": "Taro Purple"}	2026-01-01 00:00:00+00	t	1640000
11	7	Trắng White	5690000	37	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	{"Màu sắc": "Trắng White"}	2026-01-07 00:00:00+00	t	4270000
3	2	i5-13420H - 16GB / 512GB - Đen Obsidian	21490000	28	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199621/techstore/variants/gi6to7t0j4btgls6xmci.png	{"Màu sắc": "Đen Obsidian", "Cấu hình (RAM/SSD)": "i5-13420H - 16GB / 512GB"}	2026-01-01 00:00:00+00	t	16120000
19	14	Trời đêm - 256GB	64990000	20	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-512gb.jpg	{"Màu sắc": "Trời đêm", "Dung lượng": "256GB"}	2026-10-22 12:40:30.463254+00	t	40000000
21	14	Trời đêm - 512GB	71490000	20	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-512gb.jpg	{"Màu sắc": "Trời đêm", "Dung lượng": "512GB"}	2026-10-22 13:05:50.39264+00	t	50810000
17	12	Trắng White	990000	39	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-2.jpg.webp	{"Màu sắc": "Trắng White"}	2026-01-12 00:00:00+00	t	740000
12	8	27 inch 2K QHD (2560x1440)	10990000	18	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_5.jpg	{"Kích thước & Độ phân giải": "27 inch 2K QHD (2560x1440)"}	2026-01-08 00:00:00+00	t	8240000
15	10	Bạc Titanium Silver	1090000	46	https://cdn2.cellphones.com.vn/insecure/rs:fill:300:300/q:100/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-18-pro-max-01.jpg	{"Màu sắc": "Bạc Titanium Silver"}	2026-01-10 00:00:00+00	f	820000
13	9	165Hz Fast IPS	6490000	27	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_8_.png	{"Tần số quét": "165Hz Fast IPS"}	2026-01-09 00:00:00+00	t	4870000
10	6	Đen	2190000	58	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/c/h/chuot-khong-day-bluetooth-logitech-mx-master-3s-3.jpg	{"Màu sắc": "Đen"}	2026-01-06 00:00:00+00	t	1640000
9	6	Xám	2190000	44	https://meta.vn/Data/image/2026/09/19/chuot-khong-day-logitech-mx-master-3s-xam.jpg	{"Màu sắc": "Xám"}	2026-01-06 00:00:00+00	t	1640000
8	5	Trắng	14990000	20	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0_13_.png	{"Màu sắc": "Trắng"}	2026-01-05 00:00:00+00	t	11220000
2	1	Ultra 7 - 32GB / 1TB - Bạc Foggy Silver	31990000	20	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/t/e/text_ng_n_4__2_70.png	{"Màu sắc": "Bạc Foggy Silver", "Cấu hình (RAM/SSD)": "Ultra 7 - 32GB / 1TB"}	2026-01-01 00:00:00+00	f	24000000
4	3	Đen Nhám Midnight Black	6990000	49	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/WH1000XM5_BME_msc6t.png?v=1784027421	{"Màu sắc": "Đen Nhám Midnight Black"}	2026-01-01 00:00:00+00	t	5240000
\.


--
-- Data for Name: products; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.products (product_id, product_name, category_id, description, image_url, variant_attributes, created_at, is_active) FROM stdin;
7	Tai nghe không dây Apple AirPods Pro 2 (USB-C MagSafe)	2	Tai nghe chống ồn Apple với chip H2, âm thanh không gian cá nhân hóa và cổng sạc USB-C chống bụi kháng nước IP54.	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/a/p/apple-airpods-pro-2-usb-c.png	["Màu sắc"]	2026-01-07 00:00:00+00	t
6	Chuột công thái học không dây Logitech MX Master 3S	3	Chuột văn phòng và lập trình đỉnh cao với công nghệ cuộn MagSpeed siêu tốc, cảm biến 8000 DPI Darkfield và Silent Click êm ái.	https://resource.logitech.com/w_544,h_544,ar_1,c_fill,q_auto,f_auto,dpr_2.0/d_transparent.gif/content/dam/logitech/en/products/mice/mx-master-3s/2025-update/mx-master-3s-graphite-sustainability-gallery-4.png	["Màu sắc"]	2026-01-06 00:00:00+00	t
5	Robot hút bụi lau nhà Xiaomi Dreame L10s Ultra	4	Robot dọn nhà thông minh tự động giặt sấy giẻ, tự đổ rác và bơm nước lau sàn, lực hút 5300Pa với AI camera tránh chướng ngại vật.	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/r/o/robot-hut-bui-dreame-l10s-ultra-gen-3-0-123462405.jpg	["Màu sắc"]	2026-01-01 00:00:00+00	t
1	Laptop ASUS Zenbook 14 OLED UX3405	1	Laptop mỏng nhẹ cao cấp màn hình OLED 120Hz, chip Intel Core Ultra thế hệ mới tích hợp NPU AI.	https://lapvip.com.vn/upload/anh-san-pham/asus-zenbook-14-1742546640-800x.jpeg	["Cấu hình (RAM/SSD)", "Màu sắc"]	2026-01-01 00:00:00+00	t
3	Tai nghe chụp tai Sony WH-1000XM5	2	Tai nghe chống ồn chủ động đỉnh cao với bộ xử lý V1 và HD QN1, chất âm Hi-Res Audio, thời lượng pin 30h.	https://cdn.shopify.com/s/files/1/0298/6259/2571/files/01_70b09324-e4c2-4170-ae9e-97fa9a90dcb0.png?v=1766480286	["Màu sắc"]	2026-01-01 00:00:00+00	t
4	Bàn phím cơ không dây FL-Esports GP75	3	Bàn phím cơ layout 75% 3 chế độ kết nối (Bluetooth/2.4G/Dây), mạch xuôi, foam tiêu âm Poron cao cấp.	https://down-vn.img.susercontent.com/file/vn-11134201-23030-jlg8wq4k0fov36.webp	["Màu sắc", "Switch"]	2026-01-01 00:00:00+00	t
2	Laptop Gaming Acer Nitro V 15	1	Laptop gaming hiệu năng cao card đồ họa RTX 4050, tản nhiệt buồng hơi kép, tần số quét 144Hz.	https://res.cloudinary.com/dee3yhjgd/image/upload/v1796199545/techstore/products/hnditauzkwyviolm3aya.png	["Cấu hình (RAM/SSD)", "Màu sắc"]	2026-01-01 00:00:00+00	t
10	Củ sạc nhanh Anker Prime 67W GaN 3 Cổng (A2669)	6	Củ sạc công nghệ GaNPrime siêu nhỏ gọn với 2 cổng USB-C và 1 cổng USB-A, hỗ trợ sạc nhanh cho Laptop MacBook, iPhone và iPad.	https://product.hstatic.net/1000153276/product/sac_3_cong_anker_prime_67w_gan_-_a2669_3_d3a5e6ce1f7f41c08b12fe7bcddae14d_grande.png	["Màu sắc"]	2026-01-10 00:00:00+00	t
9	Màn hình Gaming LG UltraGear 27GR75Q-B 27 inch 2K 165Hz	5	Màn hình gaming Fast IPS 1ms G-Sync Compatible, độ phân giải QHD 2K, 165Hz cho trải nghiệm thể thao điện tử chuẩn esport.	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:100/plain/https://cellphones.com.vn/media/catalog/product/m/a/man-hinh-gaming-lg-ultragear-27gr75q-27-inch_10_.png	["Tần số quét"]	2026-01-09 00:00:00+00	t
8	Màn hình đồ họa Dell UltraSharp U2724D 27 inch 2K 120Hz	5	Màn hình chuyên nghiệp chuẩn đồ họa tấm nền IPS Black độ tương phản 2000:1, độ phân giải 2K QHD tần số quét 120Hz mượt mà.	https://anphat.com.vn/media/product/46996_dell_ultrasharp_u2724d_upweb_2.jpg	["Kích thước & Độ phân giải"]	2026-01-08 00:00:00+00	t
14	iPhone Dou	7	Dòng điện thoại thông minh iPhone Dou thiết kế màn hình kép, chip A19 Bionic mạnh mẽ	https://cdn2.cellphones.com.vn/insecure/rs:fill:358:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/i/p/iphone-duo-01.jpg	["Màu sắc", "Dung lượng"]	2026-10-22 12:40:30.46324+00	t
11	Pin sạc dự phòng Anker 737 PowerCore 24000mAh 140W	6	Pin sạc dự phòng công suất khủng 140W chuẩn PD 3.1 với màn hình hiển thị số thông minh trực quan theo thời gian thực.	https://cdn2.cellphones.com.vn/insecure/rs:fill:0:358/q:90/plain/https://cellphones.com.vn/media/catalog/product/f/r/frame_3_1__2_7.png	["Dung lượng"]	2026-01-11 00:00:00+00	t
12	Đèn bàn bảo vệ thị lực Xiaomi Yeelight Pro Smart LED	4	Đèn học và làm việc thông minh đạt chuẩn ánh sáng quốc gia AA, tích hợp điều khiển từ xa qua ứng dụng và trợ lý ảo Apple HomeKit.	https://smarthomekit.vn/wp-content/uploads/2021/11/yeelight-z1-pro-1.jpg.webp	["Màu sắc"]	2026-01-12 00:00:00+00	t
\.


--
-- Data for Name: promotion_campaigns; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.promotion_campaigns (campaign_id, name, description, start_date, end_date, is_active, created_at) FROM stdin;
1	Chiến dịch Ưu đãi Tổng hợp 2026	Chiến dịch mặc định chứa các ưu đãi sản phẩm, hóa đơn và voucher được chuyển đổi.	2026-01-01 00:00:00+00	2026-12-31 23:59:59+00	t	2026-12-14 03:20:16.812931+00
2	Giáng Sinh & Chào Năm Mới 2027	Đợt ưu đãi đặc biệt dịp Giáng Sinh và Tết Dương Lịch 2027, kết hợp giảm giá sản phẩm, ưu đãi theo mức hóa đơn và mã voucher.	2026-12-14 00:00:00+00	2027-01-15 23:59:59+00	t	2026-12-14 06:51:37.234829+00
\.


--
-- Data for Name: purchase_order_items; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.purchase_order_items (po_item_id, purchase_order_id, variant_id, import_price, quantity) FROM stdin;
6	4	10	2190000	1
14	10	6	1200000	5
17	12	1	18500000	6
18	12	12	8000000	6
19	12	4	5200000	5
20	13	2	24000000	5
21	13	8	11200000	8
22	13	13	4800000	8
23	14	21	54000000	4
24	14	3	16200000	6
25	14	16	1800000	16
1	1	20	49000000	4
2	1	19	49000000	4
4	2	21	54000000	4
33	19	2	24000000	20
34	19	16	1800000	20
35	19	19	40000000	20
36	19	8	11200000	10
37	19	21	48000000	10
\.


--
-- Data for Name: purchase_orders; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.purchase_orders (purchase_order_id, po_code, supplier_id, created_by_user_id, total_cost, status, note, created_at) FROM stdin;
4	PO-20261024-001	3	1	2190000	DRAFT	\N	2026-10-24 09:07:18.827442+00
19	PO-20261214-007FB1	4	1	220000000	COMPLETED	\N	2026-11-10 02:00:00+00
12	PO-2026Q1-001	6	2	185000000	COMPLETED	Nhập hàng đầu năm Q1/2026	2026-02-10 02:00:00+00
13	PO-2026Q2-001	7	2	248000000	COMPLETED	Nhập hàng bổ sung Q2/2026	2026-05-10 02:00:00+00
14	PO-2026Q3-001	4	2	342000000	COMPLETED	Nhập hàng cao điểm mùa tựu trường Q3/2026	2026-08-10 02:00:00+00
1	PO-20261022-001	1	1	140000000	COMPLETED	\N	2026-03-12 02:00:00+00
2	PO-20261022-002	1	1	150000000	COMPLETED	\N	2026-06-12 02:00:00+00
10	PO-20261130-415B84	5	1	95000000	COMPLETED	Nhập bổ sung bàn phím cơ FL-Esports GP75 để cập nhật giá vốn	2026-12-05 02:00:00+00
20	PO-2026-M01	1	1	110000000	COMPLETED	Nhập hàng đầu năm T1/2026	2026-01-08 02:00:00+00
21	PO-2026-M04	1	1	105000000	COMPLETED	Nhập hàng T4/2026	2026-04-08 02:00:00+00
22	PO-2026-M07	1	1	115000000	COMPLETED	Nhập hàng T7/2026	2026-07-08 02:00:00+00
23	PO-2026-M09	1	1	108000000	COMPLETED	Nhập hàng T9/2026	2026-09-08 02:00:00+00
24	PO-2026-M10	1	1	112000000	COMPLETED	Nhập hàng T10/2026	2026-10-08 02:00:00+00
25	PO-2025-Q1	1	1	275000000	COMPLETED	Nhập hàng Q1/2025	2025-02-10 02:00:00+00
26	PO-2025-Q2	1	1	290000000	COMPLETED	Nhập hàng Q2/2025	2025-05-10 02:00:00+00
27	PO-2025-Q3	1	1	285000000	COMPLETED	Nhập hàng Q3/2025	2025-08-10 02:00:00+00
28	PO-2025-Q4	1	1	310000000	COMPLETED	Nhập hàng Q4/2025	2025-11-10 02:00:00+00
29	PO-2024-Q1	1	1	240000000	COMPLETED	Nhập hàng Q1/2024	2024-02-10 02:00:00+00
30	PO-2024-Q2	1	1	255000000	COMPLETED	Nhập hàng Q2/2024	2024-05-10 02:00:00+00
31	PO-2024-Q3	1	1	250000000	COMPLETED	Nhập hàng Q3/2024	2024-08-10 02:00:00+00
32	PO-2024-Q4	1	1	270000000	COMPLETED	Nhập hàng Q4/2024	2024-11-10 02:00:00+00
33	PO-2024-M01	1	1	80000000	COMPLETED	Nhập hàng định kỳ T1/2024	2024-01-10 02:00:00+00
34	PO-2024-M03	1	1	90000000	COMPLETED	Nhập hàng định kỳ T3/2024	2024-03-10 02:00:00+00
35	PO-2024-M04	1	1	75000000	COMPLETED	Nhập hàng định kỳ T4/2024	2024-04-10 02:00:00+00
36	PO-2024-M06	1	1	85000000	COMPLETED	Nhập hàng định kỳ T6/2024	2024-06-10 02:00:00+00
37	PO-2024-M07	1	1	90000000	COMPLETED	Nhập hàng định kỳ T7/2024	2024-07-10 02:00:00+00
38	PO-2024-M09	1	1	80000000	COMPLETED	Nhập hàng định kỳ T9/2024	2024-09-10 02:00:00+00
39	PO-2024-M10	1	1	85000000	COMPLETED	Nhập hàng định kỳ T10/2024	2024-10-10 02:00:00+00
40	PO-2024-M12	1	1	75000000	COMPLETED	Nhập hàng định kỳ T12/2024	2024-12-10 02:00:00+00
41	PO-2025-M01	1	1	90000000	COMPLETED	Nhập hàng định kỳ T1/2025	2025-01-10 02:00:00+00
42	PO-2025-M03	1	1	100000000	COMPLETED	Nhập hàng định kỳ T3/2025	2025-03-10 02:00:00+00
43	PO-2025-M04	1	1	85000000	COMPLETED	Nhập hàng định kỳ T4/2025	2025-04-10 02:00:00+00
44	PO-2025-M06	1	1	95000000	COMPLETED	Nhập hàng định kỳ T6/2025	2025-06-10 02:00:00+00
45	PO-2025-M07	1	1	100000000	COMPLETED	Nhập hàng định kỳ T7/2025	2025-07-10 02:00:00+00
46	PO-2025-M09	1	1	90000000	COMPLETED	Nhập hàng định kỳ T9/2025	2025-09-10 02:00:00+00
47	PO-2025-M10	1	1	95000000	COMPLETED	Nhập hàng định kỳ T10/2025	2025-10-10 02:00:00+00
48	PO-2025-M12	1	1	85000000	COMPLETED	Nhập hàng định kỳ T12/2025	2025-12-10 02:00:00+00
\.


--
-- Data for Name: reviews; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.reviews (review_id, user_id, product_id, order_item_id, rating, comment, image_urls, reply_content, replied_at, is_hidden, created_at, updated_at) FROM stdin;
1	5	7	10	5.0	sản phẩm dùng siêu tốt, xứng đáng với giá tiền. 5 sao không có nhưng luôn!!	[]	Dạ TechStoree cảm ơn quý khách đã tin tưởng và đánh giá tích cực ạ! Chúc quý khách có trải nghiệm tuyệt vời cùng sản phẩm!	2026-10-26 13:14:58.21615+00	f	2026-10-26 11:22:26.54286+00	2026-10-26 13:14:58.21615+00
2	5	11	6	4.0	giao không đúng màu đã đặt	[]	Shop có thể đổi lại màu mình mong muốn, phí ship 2 chiều được tính cho shop.Mong bạn đổi đánh giá sao giúp shop nhé. Cảm ơn bạn nhiều!	2026-10-26 13:14:40.668053+00	f	2026-10-26 12:44:18.439248+00	2026-10-29 03:43:23.140135+00
3	5	12	15	4.5	Giao đúng sản phẩm đã đặt nhưng đóng gói hơi kém!	[]	Sản phẩm được bảo hành chính hãng 12 tháng tại TechStoree, nếu có bất kỳ lỗi kỹ thuật nào shop hỗ trợ 1 đổi 1 ngay ạ!	2026-11-18 13:17:04.317773+00	f	2026-11-18 13:14:58.484728+00	2026-11-18 13:17:31.280331+00
4	15	3	19	3.5	sản phẩm khá ổn	["https://res.cloudinary.com/dee3yhjgd/image/upload/v1795049688/techstore/reviews/inzhwdigdkw9jo5biwlu.png"]	Dạ TechStoree cảm ơn quý khách đã tin tưởng và đánh giá tích cực ạ! Chúc quý khách có trải nghiệm tuyệt vời cùng sản phẩm!	2026-11-19 00:55:16.661372+00	t	2026-11-19 00:54:53.788464+00	2026-11-19 00:55:38.810066+00
5	17	2	20	5.0	10 điểm không nhưng	[]	cảm ơn đã tin tưởng shop!	2026-11-19 01:16:41.539696+00	f	2026-11-19 01:16:17.967335+00	2026-11-19 01:18:11.547857+00
\.


--
-- Data for Name: role_permissions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.role_permissions (role_id, permission_id, assigned_at) FROM stdin;
WAREHOUSE_STAFF	Categories.Create	2026-10-18 15:13:28.318734+00
WAREHOUSE_STAFF	Categories.Update	2026-10-18 15:13:28.318735+00
WAREHOUSE_STAFF	Categories.View	2026-10-18 15:13:28.318703+00
WAREHOUSE_STAFF	Products.Create	2026-10-18 15:13:28.318735+00
WAREHOUSE_STAFF	Products.Update	2026-10-18 15:13:28.318737+00
WAREHOUSE_STAFF	Products.View	2026-10-18 15:13:28.318735+00
WAREHOUSE_STAFF	PurchaseOrders.Create	2026-10-18 15:13:28.318767+00
WAREHOUSE_STAFF	PurchaseOrders.Update	2026-10-18 15:13:28.318767+00
WAREHOUSE_STAFF	PurchaseOrders.View	2026-10-18 15:13:28.318767+00
WAREHOUSE_STAFF	Suppliers.Create	2026-10-18 15:13:28.318766+00
WAREHOUSE_STAFF	Suppliers.Update	2026-10-18 15:13:28.318766+00
WAREHOUSE_STAFF	Suppliers.View	2026-10-18 15:13:28.318737+00
ADMIN	Promotions.View	2026-11-05 02:01:47.9232+00
ADMIN	PurchaseOrders.View	2026-11-05 02:01:47.923199+00
ADMIN	Reviews.Delete	2026-11-05 02:01:47.923201+00
ADMIN	Reviews.Hide	2026-11-05 02:01:47.923201+00
ADMIN	Categories.Create	2026-11-06 17:55:36.495662+00
ADMIN	Categories.Update	2026-11-06 17:55:36.495662+00
ADMIN	Customers.Create	2026-11-06 17:55:36.495744+00
ADMIN	Customers.Update	2026-11-06 17:55:36.495744+00
ADMIN	Orders.Cancel	2026-11-06 17:55:36.495742+00
ADMIN	Orders.UpdateStatus	2026-11-06 17:55:36.495663+00
ADMIN	Products.Create	2026-11-06 17:55:36.495634+00
ADMIN	Products.Update	2026-11-06 17:55:36.495656+00
ADMIN	PurchaseOrders.Create	2026-11-06 17:55:36.49566+00
ADMIN	PurchaseOrders.Update	2026-11-06 17:55:36.49566+00
ADMIN	Reviews.Reply	2026-11-06 17:55:36.495744+00
ADMIN	Suppliers.Create	2026-11-06 17:55:36.495659+00
ADMIN	Suppliers.Update	2026-11-06 17:55:36.495659+00
ADMIN	Surveys.Assign	2026-11-06 17:55:36.495743+00
ADMIN	Surveys.Create	2026-11-06 17:55:36.495743+00
ADMIN	Surveys.Delete	2026-11-06 17:55:36.495743+00
ADMIN	Surveys.Update	2026-11-06 17:55:36.495743+00
ADMIN	Surveys.View	2026-11-06 17:55:36.495743+00
SURVEY_STAFF	Customers.Create	2026-11-18 13:16:08.957773+00
SURVEY_STAFF	Customers.Update	2026-11-18 13:16:08.957773+00
SALES_STAFF	Categories.View	2026-12-02 08:12:28.931299+00
SALES_STAFF	Orders.Cancel	2026-12-02 08:12:28.9313+00
SURVEY_STAFF	Customers.View	2026-11-18 13:16:08.957584+00
SALES_STAFF	Orders.UpdateStatus	2026-12-02 08:12:28.931303+00
SALES_STAFF	Orders.View	2026-12-02 08:12:28.9313+00
SALES_STAFF	Products.Create	2026-12-02 08:12:28.931298+00
SALES_STAFF	Products.Update	2026-12-02 08:12:28.931298+00
SALES_STAFF	Products.View	2026-12-02 08:12:28.931297+00
SALES_STAFF	Promotions.Create	2026-12-02 08:12:28.9313+00
SALES_STAFF	Promotions.Update	2026-12-02 08:12:28.9313+00
ADMIN	Categories.Delete	2026-11-05 02:01:47.923202+00
SURVEY_STAFF	Reviews.Reply	2026-11-18 13:16:08.957773+00
SURVEY_STAFF	Reviews.View	2026-11-18 13:16:08.957772+00
SURVEY_STAFF	Surveys.Assign	2026-11-18 13:16:08.957772+00
SURVEY_STAFF	Surveys.Create	2026-11-18 13:16:08.957726+00
SURVEY_STAFF	Surveys.Delete	2026-11-18 13:16:08.957772+00
ADMIN	Categories.View	2026-11-05 02:01:47.9232+00
ADMIN	Customers.Lock	2026-11-05 02:01:47.923199+00
ADMIN	Customers.View	2026-11-05 02:01:47.923199+00
SURVEY_STAFF	Surveys.Update	2026-11-18 13:16:08.957772+00
ADMIN	Employees.AssignRoles	2026-11-05 02:01:47.9232+00
ADMIN	Employees.Create	2026-11-05 02:01:47.923199+00
ADMIN	Employees.Lock	2026-11-05 02:01:47.923199+00
SURVEY_STAFF	Surveys.View	2026-11-18 13:16:08.957726+00
SURVEY_STAFF	Vouchers.View	2026-11-18 13:16:08.957773+00
ADMIN	Employees.Update	2026-11-05 02:01:47.9232+00
ADMIN	Employees.View	2026-11-05 02:01:47.923199+00
ADMIN	Invoices.View	2026-11-05 02:01:47.9232+00
ADMIN	Orders.View	2026-11-05 02:01:47.9232+00
ADMIN	Products.Delete	2026-11-05 02:01:47.923198+00
ADMIN	Products.View	2026-11-05 02:01:47.923198+00
ADMIN	Promotions.Create	2026-11-05 02:01:47.9232+00
ADMIN	Promotions.Delete	2026-11-05 02:01:47.9232+00
ADMIN	Promotions.Update	2026-11-05 02:01:47.9232+00
SALES_STAFF	Promotions.View	2026-12-02 08:12:28.9313+00
SALES_STAFF	Vouchers.Create	2026-12-02 08:12:28.931301+00
SALES_STAFF	Vouchers.Update	2026-12-02 08:12:28.931301+00
SURVEY_STAFF	Customers.Lock	2026-11-18 13:16:08.957725+00
SURVEY_STAFF	Reviews.Hide	2026-11-18 13:16:08.957773+00
SALES_STAFF	Vouchers.View	2026-12-02 08:12:28.931301+00
ADMIN	Orders.Create	2026-12-11 03:41:29.61366+00
SALES_STAFF	Orders.Create	2026-12-11 03:41:29.61366+00
SALES_STAFF	Customers.View	2026-12-11 03:41:29.61366+00
SALES_STAFF	Invoices.View	2026-12-02 08:12:28.931299+00
SALES_STAFF	Categories.Create	2026-12-02 08:12:28.931299+00
SALES_STAFF	Categories.Delete	2026-12-02 08:12:28.931302+00
SALES_STAFF	Categories.Update	2026-12-02 08:12:28.931299+00
SALES_STAFF	Products.Delete	2026-12-02 08:12:28.931299+00
SALES_STAFF	Vouchers.Delete	2026-12-02 08:12:28.931301+00
ADMIN	Reviews.View	2026-11-05 02:01:47.923201+00
ADMIN	Roles.Create	2026-11-05 02:01:47.923199+00
ADMIN	Roles.Delete	2026-11-05 02:01:47.923199+00
ADMIN	Roles.Update	2026-11-05 02:01:47.923199+00
ADMIN	Roles.View	2026-11-05 02:01:47.923199+00
ADMIN	Suppliers.Delete	2026-11-05 02:01:47.923198+00
ADMIN	Suppliers.View	2026-11-05 02:01:47.923198+00
ADMIN	Users.AssignRoles	2026-11-05 02:01:47.923201+00
ADMIN	Users.Create	2026-11-05 02:01:47.923201+00
ADMIN	Users.Lock	2026-11-05 02:01:47.923201+00
ADMIN	Users.Update	2026-11-05 02:01:47.923201+00
ADMIN	Users.View	2026-11-05 02:01:47.9232+00
ADMIN	Vouchers.Assign	2026-11-05 02:01:47.923202+00
ADMIN	Vouchers.Create	2026-11-05 02:01:47.923201+00
ADMIN	Vouchers.Delete	2026-11-05 02:01:47.923202+00
ADMIN	Vouchers.Update	2026-11-05 02:01:47.923201+00
ADMIN	Vouchers.View	2026-11-05 02:01:47.923201+00
\.


--
-- Data for Name: roles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.roles (role_id, role_name, description, is_system) FROM stdin;
ADMIN	Quản trị viên	\N	t
SALES_STAFF	Nhân viên bán hàng	\N	t
SURVEY_STAFF	Nhân viên khảo sát & CRM	\N	t
USER	Khách hàng	\N	t
WAREHOUSE_STAFF	Nhân viên quản lý kho	\N	t
\.


--
-- Data for Name: suppliers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.suppliers (supplier_id, supplier_name, phone, email, address, created_at, deleted_at, is_active) FROM stdin;
2	Sony Electronics Việt Nam	1800588885	contact@sony.com.vn	Tầng 6, Tòa nhà President Place, 93 Nguyễn Du, Q.1, TP.HCM	2026-01-02 00:00:00+00	2026-10-24 08:35:58.45211+00	t
3	Apple Authorized Distributor (Synnex FPT)	02873001010	apple-sales@synnexfpt.com.vn	Tòa nhà FPT Tân Thuận, Lô L.29B-31B-33B, Tân Thuận Đông, Q.7, TP.HCM	2026-01-03 00:00:00+00	\N	f
11	NCC A	0776830662	ncca@gmail.com	273 ADV	2026-11-10 03:58:49.671993+00	2026-11-10 03:58:55.428164+00	t
12	NCC1	0776830662	hoangnguyen71220052@gmail.com	1	2026-11-10 08:11:24.747308+00	2026-11-10 08:11:29.080252+00	t
5	Logitech Distribution Vietnam	02439743555	partner@logitech.vn	Tòa nhà Keangnam Landmark 72, Nam Từ Liêm, Hà Nội	2026-01-05 00:00:00+00	\N	t
6	Dell Technologies Vietnam	02838240315	sales@dellvietnam.vn	Tòa nhà Saigon Tower, 29 Lê Duẩn, Bến Nghé, Quận 1, TP.HCM	2026-01-06 00:00:00+00	\N	t
7	Xiaomi Smart Life Vietnam	18006888	support@mi.com.vn	Tầng 12, Tòa nhà Mapletree Business Centre, 1060 Nguyễn Văn Linh, Q.7, TP.HCM	2026-01-07 00:00:00+00	\N	t
9	Mouser Electronics	02862846888	vietnam@mouser.com	Tầng 5, Havana Tower, 132 Hàm Nghi, phường Bến Thành, TP. Hồ Chí Minh, Việt Nam	2026-10-23 15:18:14.024997+00	2026-11-10 08:33:24.175331+00	t
8	Anker Innovations Vietnam	0901234567	support@ankervietnam.vn	Tầng 3, Tòa nhà Rivera Park, 69 Vũ Trọng Phụng, Thanh Xuân, Hà Nội	2026-01-08 00:00:00+00	\N	t
4	Samsung Electronics HCMC CE Complex	1800588889	b2b.support@samsung.com	Khu Công Nghệ Cao, TP. Thủ Đức, TP.HCM	2026-01-04 00:00:00+00	\N	t
1	Công ty TNHH ASUS Việt Nam	18006588	support@asus.com.vn	Tầng 5, Tòa nhà Viettel, 285 Cách Mạng Tháng 8, Q.10, TP.HCM	2026-01-01 00:00:00+00	2026-10-24 07:51:39.427147+00	t
10	Công ty TNHH ASUS Việt Nam	18006588	support@asus.com.vn	Tầng 5, Tòa nhà Viettel, 285 Cách Mạng Tháng 8, Q.10, TP.HCM	2026-10-24 08:32:54.163511+00	\N	t
\.


--
-- Data for Name: survey_answers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.survey_answers (assignment_id, question_id, selected_option_id, text_answer, answer_id) FROM stdin;
5	1	1	\N	1
5	2	\N	Chống ồn tốt hơn	2
9	8	22	\N	3
9	9	26	\N	4
9	10	29	\N	5
9	10	30	\N	6
9	10	31	\N	7
9	11	35	\N	8
50	19	56	\N	9
50	20	59	\N	10
50	20	60	\N	11
57	22	63	\N	13
57	23	68	\N	14
57	23	69	\N	15
57	23	70	\N	16
57	24	\N	tôi rất thích	17
58	29	81	\N	18
58	30	84	\N	19
58	30	85	\N	20
58	30	86	\N	21
58	31	\N	test	22
59	29	82	\N	23
59	30	85	\N	24
59	30	86	\N	25
59	31	\N	trả lời	26
\.


--
-- Data for Name: survey_assignments; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.survey_assignments (assignment_id, survey_id, user_id, assigned_at, completed_at, is_notified, notified_at) FROM stdin;
5	1	5	2026-10-20 08:14:08.088127+00	2026-10-20 08:15:56.853887+00	f	\N
7	1	7	2026-10-23 04:02:25.956441+00	\N	f	\N
9	2	5	2026-10-26 14:23:05.478027+00	2026-10-26 14:34:24.52425+00	t	2026-10-26 14:26:20.552712+00
50	5	5	2026-10-26 15:41:25.274075+00	2026-10-26 15:45:17.869942+00	t	2026-10-26 15:45:03.555438+00
56	6	5	2026-11-14 08:57:58.935354+00	\N	t	2026-11-14 08:58:15.009105+00
57	6	15	2026-11-19 00:49:14.214237+00	2026-11-19 00:50:04.697525+00	t	2026-11-19 00:49:28.993858+00
58	9	16	2026-11-19 01:13:30.787618+00	2026-11-19 01:13:50.610554+00	t	2026-11-19 01:13:35.554962+00
59	9	17	2026-11-19 01:13:30.787618+00	2026-11-19 01:14:32.911232+00	t	2026-11-19 01:14:20.920349+00
\.


--
-- Data for Name: survey_options; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.survey_options (option_id, question_id, option_text, order_num) FROM stdin;
1	1	Dưới 8.000.000 VNĐ	1
2	1	Từ 8.000.000 - 10.000.000 VNĐ	2
3	1	Trên 10.000.000 VNĐ	3
21	8	Chơi game bom tấn AAA / Thể thao điện tử eSports chuyên nghiệp	1
22	8	Lập trình phần mềm, nghiên cứu Trí tuệ Nhân tạo (AI) & Khoa học Dữ liệu	2
23	8	Thiết kế đồ họa, dựng video 4K & Render mô hình 3D	3
24	8	Học tập, làm việc văn phòng và giải trí đa phương tiện cơ bản	4
25	9	Dưới 15.000.000 VNĐ (Phân khúc phổ thông)	1
26	9	Từ 15.000.000 - 25.000.000 VNĐ (Phân khúc tầm trung)	2
27	9	Từ 25.000.000 - 40.000.000 VNĐ (Phân khúc cận cao cấp)	3
28	9	Trên 40.000.000 VNĐ (Phân khúc Hi-end cao cấp)	4
29	10	Card đồ họa rời mạnh mẽ (NVIDIA GeForce RTX 40/50 Series)	1
30	10	Vi xử lý thế hệ mới tích hợp chip NPU tăng tốc tác vụ Trí tuệ nhân tạo (AI PC)	2
31	10	Màn hình chuẩn màu cao (OLED, 100% DCI-P3, tần số quét 165Hz+)	3
32	10	Thiết kế mỏng nhẹ, thời lượng pin ấn tượng và vỏ hợp kim nhôm sang trọng	4
33	10	Hệ thống tản nhiệt buồng hơi mát mẻ và khả năng nâng cấp RAM/SSD linh hoạt	5
34	11	Giá bán cạnh tranh hàng đầu thị trường cùng nhiều mã Voucher độc quyền	1
35	11	Cam kết 100% hàng chính hãng, chính sách 1 đổi 1 và bảo hành minh bạch	2
36	11	Đội ngũ chuyên viên tư vấn kỹ thuật am hiểu sâu, hỗ trợ giải đáp tận tình	3
37	11	Giao hàng hỏa tốc trong 2 giờ và dịch vụ chăm sóc hậu mãi chu đáo	4
55	19	Thương hiệu và độ bền (Logitech, Razer, Corsair, Keychron)	1
56	19	Cảm giác bấm và độ phản hồi (Switch cơ học, Polling rate cao)	2
57	19	Thiết kế công thái học, hỗ trợ đèn LED RGB tùy biến	3
58	19	Mức giá hợp lý và chế độ bảo hành chính hãng	4
59	20	Hỗ trợ 3 chế độ kết nối linh hoạt (Bluetooth, 2.4GHz không độ trễ, Cáp Type-C)	1
60	20	Thời lượng pin dài (trên 60 giờ sử dụng liên tục)	2
61	20	Mạch Hotswap dễ dàng nâng cấp và thay đổi Switch	3
62	20	Phần mềm chuyên nghiệp hỗ trợ cài đặt Macro và đồng bộ RGB	4
63	22	Thương hiệu và độ bền (Logitech, Razer, Corsair, Keychron)	1
64	22	Cảm giác bấm và độ phản hồi (Switch cơ học, Polling rate cao)	2
65	22	Thiết kế công thái học, hỗ trợ đèn LED RGB tùy biến	3
66	22	Mức giá hợp lý và chế độ bảo hành chính hãng	4
67	23	Hỗ trợ 3 chế độ kết nối linh hoạt (Bluetooth, 2.4GHz không độ trễ, Cáp Type-C)	1
68	23	Thời lượng pin dài (trên 60 giờ sử dụng liên tục)	2
69	23	Mạch Hotswap dễ dàng nâng cấp và thay đổi Switch	3
70	23	Phần mềm chuyên nghiệp hỗ trợ cài đặt Macro và đồng bộ RGB	4
81	29	1	1
82	29	2	2
83	29	3	3
84	30	1	1
85	30	2	2
86	30	3	3
\.


--
-- Data for Name: survey_questions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.survey_questions (question_id, survey_id, question_text, question_type, is_required, order_num) FROM stdin;
1	1	Bạn kỳ vọng mức giá niêm yết của Sony WH-1000XM6 khoảng bao nhiêu?	SINGLE_CHOICE	t	1
2	1	Bạn có đóng góp ý kiến hoặc kỳ vọng tính năng gì mới ở thế hệ Sony XM6 này?	TEXT	t	2
8	2	Mục đích chính của bạn khi tìm kiếm hoặc nâng cấp Laptop trong năm 2026 là gì?	SINGLE_CHOICE	t	1
9	2	Mức ngân sách bạn dự kiến đầu tư cho một chiếc máy tính xách tay mới là bao nhiêu?	SINGLE_CHOICE	t	2
10	2	Những tiêu chí phần cứng nào bạn ưu tiên hàng đầu khi chọn mua máy? (Có thể chọn nhiều đáp án)	MULTI_CHOICE	t	3
11	2	Điều gì tại TechStoree khiến bạn cảm thấy hài lòng và tin tưởng nhất khi mua sắm đồ công nghệ?	SINGLE_CHOICE	t	4
12	2	Bạn có đề xuất dòng sản phẩm công nghệ hoặc dịch vụ nào để TechStoree phục vụ bạn tốt hơn trong tương lai không?	TEXT	f	5
19	5	Khi chọn mua bàn phím cơ hoặc chuột gaming, yếu tố nào quan trọng nhất đối với bạn?	SINGLE_CHOICE	t	1
20	5	Những tính năng nào bạn đặc biệt ưu tiên khi sử dụng phụ kiện gaming không dây? (Có thể chọn nhiều đáp án)	MULTI_CHOICE	t	2
21	5	Bạn có đóng góp ý kiến hoặc mong muốn TechStoree mở bán thêm những thương hiệu / phụ kiện công nghệ nào trong thời gian tới?	TEXT	f	3
22	6	Khi chọn mua bàn phím cơ hoặc chuột gaming, yếu tố nào quan trọng nhất đối với bạn?	SINGLE_CHOICE	t	1
23	6	Những tính năng nào bạn đặc biệt ưu tiên khi sử dụng phụ kiện gaming không dây? (Có thể chọn nhiều đáp án)	MULTI_CHOICE	t	2
24	6	Bạn có đóng góp ý kiến hoặc mong muốn TechStoree mở bán thêm những thương hiệu / phụ kiện công nghệ nào trong thời gian tới?	TEXT	f	3
29	9	Câu 1	SINGLE_CHOICE	t	1
30	9	Câu 2	MULTI_CHOICE	t	2
31	9	Câu 3	TEXT	t	3
\.


--
-- Data for Name: surveys; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.surveys (survey_id, title, description, reward_voucher_id, is_active, created_at, start_at, expired_at) FROM stdin;
9	Khảo sát test	\N	1	t	2026-11-19 01:13:08.180367+00	\N	\N
5	Khảo sát Nhu cầu Phụ kiện Gaming Gear & Thiết bị Ngoại vi 2026	TechStoree mong muốn lắng nghe sở thích của bạn về các sản phẩm Gaming Gear (bàn phím cơ, chuột không dây, tai nghe gaming). Hoàn thành khảo sát chỉ với 3 câu hỏi để nhận ngay Voucher ưu đãi giảm 15% phụ kiện (Mã: GEARPRO15) vào ví cá nhân!	6	t	2026-10-26 15:41:25.116872+00	\N	2026-12-31 23:59:59+00
2	Khảo sát về nhu cầu nâng cấp Laptop Gaming & Trí tuệ Nhân tạo (AI) 2026	TechStoree trân trọng lắng nghe ý kiến của bạn về xu hướng công nghệ, nhu cầu sử dụng Laptop Gaming và tích hợp chip AI. Hoàn thành khảo sát chỉ trong 2 phút để nhận ngay Voucher 100.000đ vào ví quà tặng cá nhân!	2	t	2026-10-26 14:23:05.356745+00	\N	2026-11-25 23:59:59+00
1	Thăm dò nhu cầu Tai nghe chống ồn Sony WH-1000XM6 (2026)	Khảo sát ý kiến khách hàng về mức giá và tính năng kỳ vọng của dòng tai nghe cao cấp Sony WH-1000XM6 sắp mở bán. Nhận ngay Voucher giảm giá sau khi hoàn thành!	1	t	2026-01-05 00:00:00+00	\N	2026-11-04 03:00:00+00
6	Khảo sát Nhu cầu Phụ kiện Gaming Gear & Thiết bị Ngoại vi 2026 (Phiên bản mới)	TechStoree mong muốn lắng nghe sở thích của bạn về các sản phẩm Gaming Gear (bàn phím cơ, chuột không dây, tai nghe gaming). Hoàn thành khảo sát chỉ với 3 câu hỏi để nhận ngay Voucher ưu đãi giảm 15% phụ kiện (Mã: GEARPRO15) vào ví cá nhân!	6	t	2026-11-13 02:16:03.440055+00	\N	\N
\.


--
-- Data for Name: user_roles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_roles (user_id, role_id, assigned_at, assigned_by_user_id) FROM stdin;
1	ADMIN	2026-10-18 15:13:28.958307+00	\N
2	WAREHOUSE_STAFF	2026-10-18 15:13:29.406064+00	\N
3	SALES_STAFF	2026-10-18 15:13:29.597704+00	\N
5	USER	2026-10-18 15:13:30.020717+00	\N
6	SURVEY_STAFF	2026-10-23 13:45:44.11134+00	1
8	SALES_STAFF	2026-11-03 07:04:46.016979+00	1
7	USER	2026-11-13 01:37:00.521739+00	1
15	USER	2026-11-19 00:48:41.087191+00	4
16	USER	2026-11-19 01:10:12.607689+00	\N
17	USER	2026-11-19 01:11:21.498568+00	4
4	WAREHOUSE_STAFF	2026-12-07 16:20:15.819254+00	1
\.


--
-- Data for Name: user_vouchers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_vouchers (user_voucher_id, user_id, voucher_id, assigned_type, assigned_at, is_used, used_at, order_id) FROM stdin;
3	5	1	CLAIMED	2026-10-27 07:13:11.2294+00	t	2026-10-27 07:13:11.2294+00	12
2	5	6	SURVEY_REWARD	2026-10-26 15:45:17.932989+00	t	2026-11-10 09:50:56.14241+00	14
4	16	1	SURVEY_REWARD	2026-11-19 01:13:50.63555+00	f	\N	\N
5	17	1	SURVEY_REWARD	2026-11-19 01:14:32.937013+00	f	\N	\N
6	5	3	CLAIMED	2026-12-08 09:48:45.227539+00	t	2026-12-08 09:48:45.227539+00	\N
1	5	2	SURVEY_REWARD	2026-10-26 14:34:24.586387+00	t	2026-12-08 10:16:37.671182+00	\N
7	5	4	CLAIMED	2026-12-08 10:17:17.448002+00	t	2026-12-08 10:17:17.448002+00	\N
8	17	3	CLAIMED	2026-12-11 04:07:05.616431+00	t	2026-12-11 04:07:05.616431+00	57
13	5	5	CLAIMED	2026-12-11 14:01:09.531158+00	t	2026-12-11 14:01:09.531158+00	64
14	5	2	CLAIMED	2026-12-11 14:19:46.804339+00	t	2026-12-11 14:19:46.804339+00	65
17	5	9	CLAIMED	2026-12-14 06:58:16.345727+00	t	2026-12-14 06:58:16.345727+00	66
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.users (user_id, username, password_hash, email, full_name, phone, is_locked, created_at, refresh_token, refresh_token_expiry_time, created_by_user_id) FROM stdin;
7	huyngoo	$2a$11$l871QxsGezFaW1jhjvOJkeoZcShEb/oqre8lAVDda.c3jNvOFZq4q	huyngoo@gmail.com	Ngô Đức Huy	098765432	f	2026-10-22 04:09:16.215839+00	\N	\N	4
15	nguyenduc0609	$2a$11$HKF5KayLeftGow8QZWLWFOd.p4DFgwAe.s2MdXvEOZbXAFluYfUTi	nguyenduc06092005@gmail.com	Nguyễn Thành Đức	0923219754	f	2026-11-19 00:48:41.085717+00	\N	\N	4
16	son7nui	$2a$11$u5aOYSUHamH.CDtBnBksn.VrzGOFJ2OwdB5R.YtHSriAttMRy4wC2	nguyenhongson@gmail.com	Nguyễn Hồng Sơn	\N	t	2026-11-19 01:10:12.607686+00	\N	\N	\N
6	cskh	$2a$11$/Pn./Mk3opMLUAV0P7oGxOVLNK1GKrj75Dle.erfG1xgNl6pX7rsS	survey02@techstore.vn	Phạm Quỳnh Như	0795419019	f	2026-10-20 08:43:48.864524+00	\N	\N	1
8	sales02	$2a$11$Ve9waVA6Mt8wRI/e/Igm5e5l0iQTaVy/m6DFRD6sOmHusp.Qo0E3G	sales02@techstoree.vn	Huỳnh Hoàng Gia Bảo	0981235678	f	2026-11-03 07:04:46.014748+00	\N	\N	1
4	crm01	$2a$11$LbmgxsDH4Lv4QK1rP1xNluH7IbQpC.iEvkUoXnedgvJ.XJ9XpkyWi	survey01@techstoree.vn	Trần Minh Huy	0900000004	f	2026-10-18 15:13:29.798742+00	xEpctc741P53zuOYkm6gNX98OR6UbIG9QzpETzICjU7vv1KGI9LwUpZQVakSZXdwhlZbXy7zXYkrbyLNRY1m6Q==	2026-11-26 01:20:30.996087+00	\N
3	sales01	$2a$11$Ve9waVA6Mt8wRI/e/Igm5e5l0iQTaVy/m6DFRD6sOmHusp.Qo0E3G	sales01@techstoree.vn	Lê Phan Minh Hằng	0900000003	f	2026-10-18 15:13:29.597702+00	qgRsIfMSJKPrV3ykLLj3cDpsc3YjjyQF2X9+mdnGCdrWFq94KeHe1EDJcH14ng2p+oMn+YfoWp5wti+iZwUm7A==	2026-12-18 13:54:58.786838+00	\N
17	taiphung	$2a$11$G0h9O3swuLuQYOVXe1tY3OnUi.0YV5vjpYFuKVj9ICS.3nHYQ4UFa	taiphung@gmail.com	Phùng Phú Tài	0987654321	f	2026-11-19 01:11:21.498507+00	Gjx4U5CGhtN6X0nGE9EmZpoztCk4lvmJHpekjNu+Pw4KJ0wSm8kntRkrZ/V6vsKjE8dIkCn4ZJoOdPxjlVtckA==	2026-11-26 01:21:13.854139+00	4
2	kho01	$2a$11$EPZAR3B8WNcacEQuSR..lO5I3jRQFNAXC2Z0G3.W6FKMYnjOJzLMK	warehouse01@techstoree.vn	Nguyễn Văn Khang	0900000002	f	2026-10-18 15:13:29.406062+00	8vaQ6JH3Nh/VmZ9eptWAxnWhzQDALMg8Qyc5c9kWZT3isTjK8nYWfRDW4BYgOFK6We/f40GAAPJygUZ7o0fleQ==	2026-12-18 04:18:23.096759+00	\N
5	iamhoang05	$2a$11$CEXG472oyYqd9ulH0.cY2emIZALkGJmVDkZi9BDPw4jN/cZNznpGe	khachhang@gmail.com	Nguyễn Huy Hoàng	0795419019	f	2026-10-18 15:13:30.020715+00	AY4z17rnopdDjpvW5pkvbROmZx2qMvknSpqCAqpTU1eOsdoEp5pMJIarr5qqQ+iTieEWzdG4iOAiuSGR7EJq0A==	2026-12-21 16:40:10.566869+00	\N
1	admin	$2a$11$iNe9EKbIl6CH18Y6CBmGyu6ek2p26HtUqVFmDOAcTGMAgG/MHAKG.	admin@techstoree.vn	Hoàng Mạnh Thanh Hà	0123456789	f	2026-10-18 15:13:28.958156+00	xaHQTetTJvLFGtfh+KSLqGTKsnJH6pVnvuGHQuRVWi/hgBVOAS9UaQ1FlYgdSDxFlSDwxSHwsu942/ObG2qQIA==	2026-12-23 06:00:45.577007+00	\N
\.


--
-- Data for Name: vouchers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.vouchers (voucher_id, code, title, description, discount_type, discount_value, min_order_value, max_discount_amount, usage_limit, used_count, limit_per_user, is_active, is_public, created_at, campaign_id) FROM stdin;
4	VIPMEGA500K	Đặc Quyền Khách Hàng VIP - Giảm 500.000đ	Giảm ngay 500.000đ cho các đơn hàng giá trị cao từ 10.000.000đ (Laptop, Màn hình chuyên nghiệp, Robot hút bụi cao cấp).	FIXED_AMOUNT	500000.00	10000000.00	\N	100	1	30	t	t	2026-10-18 15:13:30.536377+00	1
3	FLASHSALE10	Siêu Hội Mua Sắm - Giảm 10% (Tối đa 300K)	Giảm 10% tối đa 300.000đ cho đơn hàng từ 1.500.000đ trên toàn bộ sản phẩm cửa hàng.	PERCENTAGE	10.00	1500000.00	300000.00	300	2	35	t	t	2026-10-18 15:13:30.53289+00	1
6	GEARPRO15	Bàn Phím & Chuột Gear Pro - Giảm 15%	Giảm 15% tối đa 250.000đ khi mua combo phím cơ FL-Esports hoặc chuột công thái học Logitech MX Master.	PERCENTAGE	15.00	1000000.00	250000.00	400	1	40	t	t	2026-10-18 15:13:30.540374+00	1
9	SINHNHATVIP20	Mừng Sinh Nhật Khách Hàng - Giảm 20%	Ưu đãi sinh nhật giảm 20% tối đa 500.000đ cho đơn hàng từ 1.000.000đ.	PERCENTAGE	20.00	1000000.00	500000.00	150	1	30	t	t	2026-10-18 15:13:30.546361+00	1
10	WEEKENDTECH70K	Cuối Tuần Công Nghệ - Giảm 70.000đ	Giảm 70.000đ cho đơn hàng từ 800.000đ vào mỗi dịp thứ 7 và Chủ nhật hàng tuần.	FIXED_AMOUNT	70000.00	800000.00	\N	600	0	48	t	f	2026-10-18 15:13:30.548195+00	1
11	SONYXM6REWARD	Quà Tặng Khảo Sát Sony XM6 - Giảm 200.000đ	Voucher độc quyền tặng thưởng cho khách hàng sau khi hoàn thành bài khảo sát thăm dò Sony WH-1000XM6.	FIXED_AMOUNT	200000.00	1000000.00	\N	500	0	36	t	f	2026-10-18 15:13:30.54993+00	1
8	SMARTHOME12	Ngôi Nhà Thông Minh - Giảm 12% (Tối đa 400K)	Giảm 12% tối đa 400.000đ khi sắm thiết bị SmartHome (Robot hút bụi, Đèn bảo vệ thị lực) từ 2.000.000đ.	PERCENTAGE	12.00	2000000.00	400000.00	250	0	42	t	t	2026-10-18 15:13:30.544396+00	1
7	APPLEFAN200K	Tín Đồ Táo Khuyết - Giảm 200.000đ	Giảm ngay 200.000đ cho đơn hàng thiết bị Apple chính hãng (AirPods Pro 2) từ 5.000.000đ.	FIXED_AMOUNT	200000.00	5000000.00	\N	200	0	38	t	t	2026-10-18 15:13:30.542201+00	1
1	CHAOBANMOI50K	Voucher Chào Bạn Mới - Giảm 50.000đ	Giảm ngay 50.000đ cho đơn hàng đầu tiên từ 500.000đ khi đăng ký và mua sắm tại TechStoree.	FIXED_AMOUNT	50000.00	500000.00	\N	1000	1	45	t	t	2026-10-18 15:13:30.498091+00	1
5	LAPTOPGAMING1TR	Chiến Game Thả Ga - Giảm 1.000.000đ Laptop	Giảm thẳng 1.000.000đ khi đặt mua bất kỳ laptop gaming hoặc đồ họa có giá trị từ 18.000.000đ.	FIXED_AMOUNT	1000000.00	18000000.00	\N	50	1	32	t	t	2026-10-18 15:13:30.538453+00	1
2	TECHSTORE100K	Ưu Đãi Công Nghệ - Giảm 100.000đ	Giảm 100.000đ áp dụng cho mọi đơn hàng thiết bị công nghệ có giá trị từ 2.000.000đ.	FIXED_AMOUNT	100000.00	2000000.00	\N	500	2	50	t	t	2026-10-18 15:13:30.530819+00	1
12	VIPKHACHQUEN300K	Tri Ân Khách Hàng Thân Thiết - Giảm 300.000đ	Voucher đặc quyền dành riêng cho khách hàng VIP và thành viên trung thành, đơn từ 6.000.000đ.	FIXED_AMOUNT	300000.00	6000000.00	\N	100	0	44	t	f	2026-10-18 15:13:30.551885+00	1
28	XMAS2026	Quà Tặng Giáng Sinh - Giảm 150.000đ	Áp dụng cho đơn hàng từ 1.500.000đ trong dịp Giáng Sinh 2026.	FIXED_AMOUNT	150000.00	1500000.00	\N	200	0	1	t	t	2026-12-14 06:51:37.234829+00	2
29	NEWYEAR2027	Chào Năm Mới 2027 - Giảm 8% (Tối đa 600K)	Áp dụng cho đơn hàng từ 4.000.000đ mừng năm mới 2027.	PERCENTAGE	8.00	4000000.00	600000.00	100	0	1	t	t	2026-12-14 06:51:37.234829+00	2
\.


--
-- Name: Suppliers_SupplierId_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public."Suppliers_SupplierId_seq"', 12, true);


--
-- Name: cart_items_cart_item_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.cart_items_cart_item_id_seq', 33, true);


--
-- Name: carts_cart_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.carts_cart_id_seq', 10, true);


--
-- Name: categories_category_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.categories_category_id_seq', 7, true);


--
-- Name: invoices_invoice_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.invoices_invoice_id_seq', 252, true);


--
-- Name: order_items_order_item_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.order_items_order_item_id_seq', 499, true);


--
-- Name: order_promotions_order_promotion_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.order_promotions_order_promotion_id_seq', 38, true);


--
-- Name: orders_order_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.orders_order_id_seq', 258, true);


--
-- Name: product_variants_variant_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.product_variants_variant_id_seq', 21, true);


--
-- Name: products_product_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.products_product_id_seq', 14, true);


--
-- Name: promotion_campaigns_campaign_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.promotion_campaigns_campaign_id_seq', 2, true);


--
-- Name: promotions_promotion_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.promotions_promotion_id_seq', 10, true);


--
-- Name: purchase_order_items_po_item_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.purchase_order_items_po_item_id_seq', 37, true);


--
-- Name: purchase_orders_purchase_order_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.purchase_orders_purchase_order_id_seq', 48, true);


--
-- Name: reviews_review_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.reviews_review_id_seq', 5, true);


--
-- Name: survey_answers_answer_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.survey_answers_answer_id_seq', 26, true);


--
-- Name: survey_assignments_assignment_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.survey_assignments_assignment_id_seq', 59, true);


--
-- Name: survey_options_option_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.survey_options_option_id_seq', 86, true);


--
-- Name: survey_questions_question_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.survey_questions_question_id_seq', 31, true);


--
-- Name: surveys_survey_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.surveys_survey_id_seq', 9, true);


--
-- Name: user_vouchers_user_voucher_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.user_vouchers_user_voucher_id_seq', 17, true);


--
-- Name: users_user_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.users_user_id_seq', 23, true);


--
-- Name: vouchers_voucher_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.vouchers_voucher_id_seq', 29, true);


--
-- Name: __EFMigrationsHistory PK___EFMigrationsHistory; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."__EFMigrationsHistory"
    ADD CONSTRAINT "PK___EFMigrationsHistory" PRIMARY KEY ("MigrationId");


--
-- Name: admins PK_admins; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admins
    ADD CONSTRAINT "PK_admins" PRIMARY KEY (admin_id);


--
-- Name: cart_items PK_cart_items; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT "PK_cart_items" PRIMARY KEY (cart_item_id);


--
-- Name: carts PK_carts; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.carts
    ADD CONSTRAINT "PK_carts" PRIMARY KEY (cart_id);


--
-- Name: categories PK_categories; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT "PK_categories" PRIMARY KEY (category_id);


--
-- Name: customers PK_customers; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT "PK_customers" PRIMARY KEY (customer_id);


--
-- Name: employees PK_employees; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT "PK_employees" PRIMARY KEY (employee_id);


--
-- Name: invoices PK_invoices; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invoices
    ADD CONSTRAINT "PK_invoices" PRIMARY KEY (invoice_id);


--
-- Name: order_items PK_order_items; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT "PK_order_items" PRIMARY KEY (order_item_id);


--
-- Name: orders PK_orders; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT "PK_orders" PRIMARY KEY (order_id);


--
-- Name: permissions PK_permissions; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permissions
    ADD CONSTRAINT "PK_permissions" PRIMARY KEY (permission_id);


--
-- Name: product_promotion_variants PK_product_promotion_variants; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_promotion_variants
    ADD CONSTRAINT "PK_product_promotion_variants" PRIMARY KEY (product_promotion_id, variant_id);


--
-- Name: product_promotions PK_product_promotions; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_promotions
    ADD CONSTRAINT "PK_product_promotions" PRIMARY KEY (product_promotion_id);


--
-- Name: product_variants PK_product_variants; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_variants
    ADD CONSTRAINT "PK_product_variants" PRIMARY KEY (variant_id);


--
-- Name: products PK_products; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT "PK_products" PRIMARY KEY (product_id);


--
-- Name: purchase_order_items PK_purchase_order_items; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_items
    ADD CONSTRAINT "PK_purchase_order_items" PRIMARY KEY (po_item_id);


--
-- Name: purchase_orders PK_purchase_orders; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT "PK_purchase_orders" PRIMARY KEY (purchase_order_id);


--
-- Name: reviews PK_reviews; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reviews
    ADD CONSTRAINT "PK_reviews" PRIMARY KEY (review_id);


--
-- Name: role_permissions PK_role_permissions; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT "PK_role_permissions" PRIMARY KEY (role_id, permission_id);


--
-- Name: roles PK_roles; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT "PK_roles" PRIMARY KEY (role_id);


--
-- Name: suppliers PK_suppliers; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT "PK_suppliers" PRIMARY KEY (supplier_id);


--
-- Name: survey_answers PK_survey_answers; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_answers
    ADD CONSTRAINT "PK_survey_answers" PRIMARY KEY (answer_id);


--
-- Name: survey_assignments PK_survey_assignments; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_assignments
    ADD CONSTRAINT "PK_survey_assignments" PRIMARY KEY (assignment_id);


--
-- Name: survey_options PK_survey_options; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_options
    ADD CONSTRAINT "PK_survey_options" PRIMARY KEY (option_id);


--
-- Name: survey_questions PK_survey_questions; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_questions
    ADD CONSTRAINT "PK_survey_questions" PRIMARY KEY (question_id);


--
-- Name: surveys PK_surveys; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.surveys
    ADD CONSTRAINT "PK_surveys" PRIMARY KEY (survey_id);


--
-- Name: user_roles PK_user_roles; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT "PK_user_roles" PRIMARY KEY (user_id, role_id);


--
-- Name: user_vouchers PK_user_vouchers; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_vouchers
    ADD CONSTRAINT "PK_user_vouchers" PRIMARY KEY (user_voucher_id);


--
-- Name: users PK_users; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT "PK_users" PRIMARY KEY (user_id);


--
-- Name: vouchers PK_vouchers; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vouchers
    ADD CONSTRAINT "PK_vouchers" PRIMARY KEY (voucher_id);


--
-- Name: order_promotions order_promotions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_promotions
    ADD CONSTRAINT order_promotions_pkey PRIMARY KEY (order_promotion_id);


--
-- Name: promotion_campaigns promotion_campaigns_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promotion_campaigns
    ADD CONSTRAINT promotion_campaigns_pkey PRIMARY KEY (campaign_id);


--
-- Name: IX_cart_items_cart_id_variant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_cart_items_cart_id_variant_id" ON public.cart_items USING btree (cart_id, variant_id);


--
-- Name: IX_cart_items_variant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_cart_items_variant_id" ON public.cart_items USING btree (variant_id);


--
-- Name: IX_carts_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_carts_user_id" ON public.carts USING btree (user_id);


--
-- Name: IX_categories_category_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_categories_category_name" ON public.categories USING btree (category_name);


--
-- Name: IX_employees_employee_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_employees_employee_code" ON public.employees USING btree (employee_code);


--
-- Name: IX_invoices_invoice_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_invoices_invoice_code" ON public.invoices USING btree (invoice_code);


--
-- Name: IX_invoices_order_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_invoices_order_id" ON public.invoices USING btree (order_id);


--
-- Name: IX_invoices_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_invoices_status" ON public.invoices USING btree (status);


--
-- Name: IX_invoices_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_invoices_user_id" ON public.invoices USING btree (user_id);


--
-- Name: IX_order_items_order_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_order_items_order_id" ON public.order_items USING btree (order_id);


--
-- Name: IX_order_items_promotion_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_order_items_promotion_id" ON public.order_items USING btree (promotion_id);


--
-- Name: IX_order_items_variant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_order_items_variant_id" ON public.order_items USING btree (variant_id);


--
-- Name: IX_order_promotions_campaign_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_order_promotions_campaign_id" ON public.order_promotions USING btree (campaign_id);


--
-- Name: IX_orders_assigned_staff_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_orders_assigned_staff_id" ON public.orders USING btree (assigned_staff_id);


--
-- Name: IX_orders_order_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_orders_order_code" ON public.orders USING btree (order_code);


--
-- Name: IX_orders_order_promotion_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_orders_order_promotion_id" ON public.orders USING btree (order_promotion_id);


--
-- Name: IX_orders_order_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_orders_order_status" ON public.orders USING btree (order_status);


--
-- Name: IX_orders_updated_by_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_orders_updated_by_user_id" ON public.orders USING btree (updated_by_user_id);


--
-- Name: IX_orders_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_orders_user_id" ON public.orders USING btree (user_id);


--
-- Name: IX_orders_voucher_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_orders_voucher_id" ON public.orders USING btree (voucher_id);


--
-- Name: IX_product_promotion_variants_variant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_product_promotion_variants_variant_id" ON public.product_promotion_variants USING btree (variant_id);


--
-- Name: IX_product_promotions_campaign_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_product_promotions_campaign_id" ON public.product_promotions USING btree (campaign_id);


--
-- Name: IX_product_variants_product_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_product_variants_product_id" ON public.product_variants USING btree (product_id);


--
-- Name: IX_products_category_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_products_category_id" ON public.products USING btree (category_id);


--
-- Name: IX_purchase_order_items_purchase_order_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_purchase_order_items_purchase_order_id" ON public.purchase_order_items USING btree (purchase_order_id);


--
-- Name: IX_purchase_order_items_variant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_purchase_order_items_variant_id" ON public.purchase_order_items USING btree (variant_id);


--
-- Name: IX_purchase_orders_created_by_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_purchase_orders_created_by_user_id" ON public.purchase_orders USING btree (created_by_user_id);


--
-- Name: IX_purchase_orders_po_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_purchase_orders_po_code" ON public.purchase_orders USING btree (po_code);


--
-- Name: IX_purchase_orders_supplier_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_purchase_orders_supplier_id" ON public.purchase_orders USING btree (supplier_id);


--
-- Name: IX_reviews_order_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_reviews_order_item_id" ON public.reviews USING btree (order_item_id);


--
-- Name: IX_reviews_product_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_reviews_product_id" ON public.reviews USING btree (product_id);


--
-- Name: IX_reviews_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_reviews_user_id" ON public.reviews USING btree (user_id);


--
-- Name: IX_role_permissions_permission_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_role_permissions_permission_id" ON public.role_permissions USING btree (permission_id);


--
-- Name: IX_survey_answers_assignment_id_question_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_survey_answers_assignment_id_question_id" ON public.survey_answers USING btree (assignment_id, question_id);


--
-- Name: IX_survey_answers_question_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_survey_answers_question_id" ON public.survey_answers USING btree (question_id);


--
-- Name: IX_survey_answers_selected_option_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_survey_answers_selected_option_id" ON public.survey_answers USING btree (selected_option_id);


--
-- Name: IX_survey_assignments_survey_id_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_survey_assignments_survey_id_user_id" ON public.survey_assignments USING btree (survey_id, user_id);


--
-- Name: IX_survey_assignments_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_survey_assignments_user_id" ON public.survey_assignments USING btree (user_id);


--
-- Name: IX_survey_options_question_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_survey_options_question_id" ON public.survey_options USING btree (question_id);


--
-- Name: IX_survey_questions_survey_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_survey_questions_survey_id" ON public.survey_questions USING btree (survey_id);


--
-- Name: IX_surveys_reward_voucher_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_surveys_reward_voucher_id" ON public.surveys USING btree (reward_voucher_id);


--
-- Name: IX_user_roles_assigned_by_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_user_roles_assigned_by_user_id" ON public.user_roles USING btree (assigned_by_user_id);


--
-- Name: IX_user_roles_role_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_user_roles_role_id" ON public.user_roles USING btree (role_id);


--
-- Name: IX_user_vouchers_order_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_user_vouchers_order_id" ON public.user_vouchers USING btree (order_id);


--
-- Name: IX_user_vouchers_user_id_voucher_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_user_vouchers_user_id_voucher_id" ON public.user_vouchers USING btree (user_id, voucher_id);


--
-- Name: IX_user_vouchers_voucher_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_user_vouchers_voucher_id" ON public.user_vouchers USING btree (voucher_id);


--
-- Name: IX_users_created_by_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_users_created_by_user_id" ON public.users USING btree (created_by_user_id);


--
-- Name: IX_users_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_users_email" ON public.users USING btree (email);


--
-- Name: IX_users_username; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_users_username" ON public.users USING btree (username);


--
-- Name: IX_vouchers_campaign_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "IX_vouchers_campaign_id" ON public.vouchers USING btree (campaign_id);


--
-- Name: IX_vouchers_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "IX_vouchers_code" ON public.vouchers USING btree (code);


--
-- Name: admins FK_admins_users_admin_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admins
    ADD CONSTRAINT "FK_admins_users_admin_id" FOREIGN KEY (admin_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: cart_items FK_cart_items_carts_cart_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT "FK_cart_items_carts_cart_id" FOREIGN KEY (cart_id) REFERENCES public.carts(cart_id) ON DELETE CASCADE;


--
-- Name: cart_items FK_cart_items_product_variants_variant_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT "FK_cart_items_product_variants_variant_id" FOREIGN KEY (variant_id) REFERENCES public.product_variants(variant_id) ON DELETE CASCADE;


--
-- Name: carts FK_carts_users_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.carts
    ADD CONSTRAINT "FK_carts_users_user_id" FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: customers FK_customers_users_customer_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT "FK_customers_users_customer_id" FOREIGN KEY (customer_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: employees FK_employees_users_employee_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT "FK_employees_users_employee_id" FOREIGN KEY (employee_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: invoices FK_invoices_orders_order_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invoices
    ADD CONSTRAINT "FK_invoices_orders_order_id" FOREIGN KEY (order_id) REFERENCES public.orders(order_id) ON DELETE RESTRICT;


--
-- Name: invoices FK_invoices_users_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invoices
    ADD CONSTRAINT "FK_invoices_users_user_id" FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE RESTRICT;


--
-- Name: order_items FK_order_items_orders_order_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT "FK_order_items_orders_order_id" FOREIGN KEY (order_id) REFERENCES public.orders(order_id) ON DELETE CASCADE;


--
-- Name: order_items FK_order_items_product_promotions_promotion_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT "FK_order_items_product_promotions_promotion_id" FOREIGN KEY (promotion_id) REFERENCES public.product_promotions(product_promotion_id) ON DELETE SET NULL;


--
-- Name: order_items FK_order_items_product_variants_variant_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT "FK_order_items_product_variants_variant_id" FOREIGN KEY (variant_id) REFERENCES public.product_variants(variant_id) ON DELETE RESTRICT;


--
-- Name: order_promotions FK_order_promotions_promotion_campaigns_campaign_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_promotions
    ADD CONSTRAINT "FK_order_promotions_promotion_campaigns_campaign_id" FOREIGN KEY (campaign_id) REFERENCES public.promotion_campaigns(campaign_id) ON DELETE RESTRICT;


--
-- Name: orders FK_orders_order_promotions_order_promotion_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT "FK_orders_order_promotions_order_promotion_id" FOREIGN KEY (order_promotion_id) REFERENCES public.order_promotions(order_promotion_id) ON DELETE SET NULL;


--
-- Name: orders FK_orders_users_assigned_staff_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT "FK_orders_users_assigned_staff_id" FOREIGN KEY (assigned_staff_id) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: orders FK_orders_users_updated_by_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT "FK_orders_users_updated_by_user_id" FOREIGN KEY (updated_by_user_id) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: orders FK_orders_users_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT "FK_orders_users_user_id" FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE RESTRICT;


--
-- Name: orders FK_orders_vouchers_voucher_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT "FK_orders_vouchers_voucher_id" FOREIGN KEY (voucher_id) REFERENCES public.vouchers(voucher_id) ON DELETE SET NULL;


--
-- Name: product_promotion_variants FK_product_promotion_variants_product_promotions_product_promo~; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_promotion_variants
    ADD CONSTRAINT "FK_product_promotion_variants_product_promotions_product_promo~" FOREIGN KEY (product_promotion_id) REFERENCES public.product_promotions(product_promotion_id) ON DELETE CASCADE;


--
-- Name: product_promotion_variants FK_product_promotion_variants_product_variants_variant_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_promotion_variants
    ADD CONSTRAINT "FK_product_promotion_variants_product_variants_variant_id" FOREIGN KEY (variant_id) REFERENCES public.product_variants(variant_id) ON DELETE CASCADE;


--
-- Name: product_promotions FK_product_promotions_promotion_campaigns_campaign_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_promotions
    ADD CONSTRAINT "FK_product_promotions_promotion_campaigns_campaign_id" FOREIGN KEY (campaign_id) REFERENCES public.promotion_campaigns(campaign_id) ON DELETE RESTRICT;


--
-- Name: product_variants FK_product_variants_products_product_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_variants
    ADD CONSTRAINT "FK_product_variants_products_product_id" FOREIGN KEY (product_id) REFERENCES public.products(product_id) ON DELETE CASCADE;


--
-- Name: products FK_products_categories_category_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT "FK_products_categories_category_id" FOREIGN KEY (category_id) REFERENCES public.categories(category_id) ON DELETE RESTRICT;


--
-- Name: purchase_order_items FK_purchase_order_items_product_variants_variant_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_items
    ADD CONSTRAINT "FK_purchase_order_items_product_variants_variant_id" FOREIGN KEY (variant_id) REFERENCES public.product_variants(variant_id) ON DELETE RESTRICT;


--
-- Name: purchase_order_items FK_purchase_order_items_purchase_orders_purchase_order_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_items
    ADD CONSTRAINT "FK_purchase_order_items_purchase_orders_purchase_order_id" FOREIGN KEY (purchase_order_id) REFERENCES public.purchase_orders(purchase_order_id) ON DELETE CASCADE;


--
-- Name: purchase_orders FK_purchase_orders_suppliers_supplier_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT "FK_purchase_orders_suppliers_supplier_id" FOREIGN KEY (supplier_id) REFERENCES public.suppliers(supplier_id) ON DELETE RESTRICT;


--
-- Name: purchase_orders FK_purchase_orders_users_created_by_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT "FK_purchase_orders_users_created_by_user_id" FOREIGN KEY (created_by_user_id) REFERENCES public.users(user_id) ON DELETE RESTRICT;


--
-- Name: reviews FK_reviews_order_items_order_item_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reviews
    ADD CONSTRAINT "FK_reviews_order_items_order_item_id" FOREIGN KEY (order_item_id) REFERENCES public.order_items(order_item_id) ON DELETE CASCADE;


--
-- Name: reviews FK_reviews_products_product_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reviews
    ADD CONSTRAINT "FK_reviews_products_product_id" FOREIGN KEY (product_id) REFERENCES public.products(product_id) ON DELETE CASCADE;


--
-- Name: reviews FK_reviews_users_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reviews
    ADD CONSTRAINT "FK_reviews_users_user_id" FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE RESTRICT;


--
-- Name: role_permissions FK_role_permissions_permissions_permission_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT "FK_role_permissions_permissions_permission_id" FOREIGN KEY (permission_id) REFERENCES public.permissions(permission_id) ON DELETE CASCADE;


--
-- Name: role_permissions FK_role_permissions_roles_role_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT "FK_role_permissions_roles_role_id" FOREIGN KEY (role_id) REFERENCES public.roles(role_id) ON DELETE CASCADE;


--
-- Name: survey_answers FK_survey_answers_survey_assignments_assignment_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_answers
    ADD CONSTRAINT "FK_survey_answers_survey_assignments_assignment_id" FOREIGN KEY (assignment_id) REFERENCES public.survey_assignments(assignment_id) ON DELETE CASCADE;


--
-- Name: survey_answers FK_survey_answers_survey_options_selected_option_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_answers
    ADD CONSTRAINT "FK_survey_answers_survey_options_selected_option_id" FOREIGN KEY (selected_option_id) REFERENCES public.survey_options(option_id) ON DELETE CASCADE;


--
-- Name: survey_answers FK_survey_answers_survey_questions_question_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_answers
    ADD CONSTRAINT "FK_survey_answers_survey_questions_question_id" FOREIGN KEY (question_id) REFERENCES public.survey_questions(question_id) ON DELETE CASCADE;


--
-- Name: survey_assignments FK_survey_assignments_surveys_survey_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_assignments
    ADD CONSTRAINT "FK_survey_assignments_surveys_survey_id" FOREIGN KEY (survey_id) REFERENCES public.surveys(survey_id) ON DELETE CASCADE;


--
-- Name: survey_assignments FK_survey_assignments_users_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_assignments
    ADD CONSTRAINT "FK_survey_assignments_users_user_id" FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: survey_options FK_survey_options_survey_questions_question_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_options
    ADD CONSTRAINT "FK_survey_options_survey_questions_question_id" FOREIGN KEY (question_id) REFERENCES public.survey_questions(question_id) ON DELETE CASCADE;


--
-- Name: survey_questions FK_survey_questions_surveys_survey_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_questions
    ADD CONSTRAINT "FK_survey_questions_surveys_survey_id" FOREIGN KEY (survey_id) REFERENCES public.surveys(survey_id) ON DELETE CASCADE;


--
-- Name: surveys FK_surveys_vouchers_reward_voucher_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.surveys
    ADD CONSTRAINT "FK_surveys_vouchers_reward_voucher_id" FOREIGN KEY (reward_voucher_id) REFERENCES public.vouchers(voucher_id) ON DELETE SET NULL;


--
-- Name: user_roles FK_user_roles_roles_role_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT "FK_user_roles_roles_role_id" FOREIGN KEY (role_id) REFERENCES public.roles(role_id) ON DELETE RESTRICT;


--
-- Name: user_roles FK_user_roles_users_assigned_by_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT "FK_user_roles_users_assigned_by_user_id" FOREIGN KEY (assigned_by_user_id) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: user_roles FK_user_roles_users_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT "FK_user_roles_users_user_id" FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: user_vouchers FK_user_vouchers_orders_order_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_vouchers
    ADD CONSTRAINT "FK_user_vouchers_orders_order_id" FOREIGN KEY (order_id) REFERENCES public.orders(order_id) ON DELETE SET NULL;


--
-- Name: user_vouchers FK_user_vouchers_users_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_vouchers
    ADD CONSTRAINT "FK_user_vouchers_users_user_id" FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: user_vouchers FK_user_vouchers_vouchers_voucher_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_vouchers
    ADD CONSTRAINT "FK_user_vouchers_vouchers_voucher_id" FOREIGN KEY (voucher_id) REFERENCES public.vouchers(voucher_id) ON DELETE CASCADE;


--
-- Name: users FK_users_users_created_by_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT "FK_users_users_created_by_user_id" FOREIGN KEY (created_by_user_id) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: vouchers FK_vouchers_promotion_campaigns_campaign_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vouchers
    ADD CONSTRAINT "FK_vouchers_promotion_campaigns_campaign_id" FOREIGN KEY (campaign_id) REFERENCES public.promotion_campaigns(campaign_id) ON DELETE RESTRICT;


--
-- PostgreSQL database dump complete
--

\unrestrict k6S2fee6qAxf8qan776jSdqkubYA8aL3aeIgvMH8H2yRGjICH5jJWJfSc0JoDfS

