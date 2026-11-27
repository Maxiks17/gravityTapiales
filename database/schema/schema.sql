


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


COMMENT ON SCHEMA "public" IS 'standard public schema';



CREATE EXTENSION IF NOT EXISTS "pg_graphql" WITH SCHEMA "graphql";






CREATE EXTENSION IF NOT EXISTS "pg_stat_statements" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "pgcrypto" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "supabase_vault" WITH SCHEMA "vault";






CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA "extensions";






CREATE TYPE "public"."stock_movement_type" AS ENUM (
    'sale',
    'purchase',
    'adjustment',
    'transfer',
    'return',
    'waste',
    'initial'
);


ALTER TYPE "public"."stock_movement_type" OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."stock_movements" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "tenant_id" "uuid" NOT NULL,
    "stock_id" "uuid" NOT NULL,
    "movement_type" "public"."stock_movement_type" NOT NULL,
    "quantity" numeric(15,4) NOT NULL,
    "quantity_before" numeric(15,4) NOT NULL,
    "quantity_after" numeric(15,4) NOT NULL,
    "reason" "text",
    "reference_id" "uuid",
    "reference_type" character varying(50),
    "user_id" "uuid",
    "created_at" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."stock_movements" OWNER TO "postgres";


COMMENT ON TABLE "public"."stock_movements" IS 'Audit trail for all stock quantity changes';



CREATE OR REPLACE FUNCTION "public"."adjust_stock"("p_stock_id" "uuid", "p_new_quantity" numeric, "p_reason" "text", "p_user_id" "uuid" DEFAULT NULL::"uuid") RETURNS "public"."stock_movements"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_current_quantity NUMERIC;
    v_tenant_id UUID;
    v_movement stock_movements%ROWTYPE;
    v_quantity_change NUMERIC;
BEGIN
    SELECT quantity, tenant_id INTO v_current_quantity, v_tenant_id
    FROM stocks WHERE id = p_stock_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Stock not found: %', p_stock_id;
    END IF;

    v_quantity_change := p_new_quantity - v_current_quantity;

    UPDATE stocks
    SET quantity = p_new_quantity, updated_at = NOW()
    WHERE id = p_stock_id;

    INSERT INTO stock_movements (
        tenant_id, stock_id, movement_type, quantity,
        quantity_before, quantity_after, reason, user_id
    ) VALUES (
        v_tenant_id, p_stock_id, 'adjustment', v_quantity_change,
        v_current_quantity, p_new_quantity, p_reason, p_user_id
    )
    RETURNING * INTO v_movement;

    RETURN v_movement;
END;
$$;


ALTER FUNCTION "public"."adjust_stock"("p_stock_id" "uuid", "p_new_quantity" numeric, "p_reason" "text", "p_user_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."auto_set_tenant_id"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$
BEGIN
    IF NEW.tenant_id IS NULL THEN
        NEW.tenant_id := get_user_tenant_id();
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."auto_set_tenant_id"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."auto_set_tenant_id_order_payments"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF NEW.tenant_id IS NULL THEN
        SELECT tenant_id INTO NEW.tenant_id
        FROM user_tenants
        WHERE user_id = auth.uid()
        LIMIT 1;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."auto_set_tenant_id_order_payments"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."auto_set_tenant_id_payment_methods"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$
BEGIN
    IF NEW.tenant_id IS NULL THEN
        SELECT tenant_id INTO NEW.tenant_id
        FROM user_tenants
        WHERE user_id = auth.uid()
        LIMIT 1;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."auto_set_tenant_id_payment_methods"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."auto_set_tenant_id_product_composition"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF NEW.tenant_id IS NULL THEN
        SELECT tenant_id INTO NEW.tenant_id
        FROM user_tenants WHERE user_id = auth.uid() LIMIT 1;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."auto_set_tenant_id_product_composition"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."auto_set_tenant_id_stock_movements"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF NEW.tenant_id IS NULL THEN
        SELECT tenant_id INTO NEW.tenant_id
        FROM user_tenants WHERE user_id = auth.uid() LIMIT 1;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."auto_set_tenant_id_stock_movements"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."auto_set_tenant_id_stocks"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF NEW.tenant_id IS NULL THEN
        SELECT tenant_id INTO NEW.tenant_id
        FROM user_tenants WHERE user_id = auth.uid() LIMIT 1;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."auto_set_tenant_id_stocks"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."auto_set_tenant_id_unit_types"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF NEW.tenant_id IS NULL THEN
        SELECT tenant_id INTO NEW.tenant_id
        FROM user_tenants WHERE user_id = auth.uid() LIMIT 1;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."auto_set_tenant_id_unit_types"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."custom_access_token_hook"("event" "jsonb") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE
    AS $$
declare
    claims jsonb;
    v_tenant_id uuid;
begin
    select ut.tenant_id
    into v_tenant_id
    from public.user_tenants ut
    where ut.user_id = (event->>'user_id')::uuid;

    claims := event->'claims';

    if v_tenant_id is not null then
        claims := jsonb_set(claims, '{"tenant_id"}', to_jsonb(v_tenant_id));
    else
        claims := claims;
    end if;

    event := jsonb_set(event, '{claims}', claims);
    return event;
end;
$$;


ALTER FUNCTION "public"."custom_access_token_hook"("event" "jsonb") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_cash_register_session_total"("last_closure_date" timestamp with time zone) RETURNS TABLE("total_amount" numeric, "order_count" bigint)
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$
DECLARE
    current_tenant_id uuid;
BEGIN
    -- Obtener el tenant_id del usuario autenticado
    current_tenant_id := (auth.jwt() ->> 'tenant_id')::uuid;
    
    RETURN QUERY
    SELECT 
        COALESCE(SUM(orders.total_amount), 0) as total_amount,
        COUNT(*)::bigint as order_count
    FROM orders
    WHERE orders.status = 'completed'
    AND (current_tenant_id IS NULL OR orders.tenant_id = current_tenant_id)
    AND (
        last_closure_date IS NULL 
        OR orders.order_date > last_closure_date
    );
END;
$$;


ALTER FUNCTION "public"."get_cash_register_session_total"("last_closure_date" timestamp with time zone) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_month_orders_count"("start_date" timestamp with time zone, "end_date" timestamp with time zone) RETURNS bigint
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$
DECLARE
    orders_count bigint;
    current_tenant_id uuid;
BEGIN
    -- Obtener el tenant_id del usuario autenticado
    current_tenant_id := (auth.jwt() ->> 'tenant_id')::uuid;
    
    SELECT COUNT(*)
    INTO orders_count
    FROM orders
    WHERE order_date >= start_date
    AND order_date <= end_date
    AND status = 'completed'
    AND (current_tenant_id IS NULL OR tenant_id = current_tenant_id);
    
    RETURN orders_count;
END;
$$;


ALTER FUNCTION "public"."get_month_orders_count"("start_date" timestamp with time zone, "end_date" timestamp with time zone) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_month_sales_total"("start_date" timestamp with time zone, "end_date" timestamp with time zone) RETURNS numeric
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$
DECLARE
    total_sales numeric;
    current_tenant_id uuid;
BEGIN
    -- Obtener el tenant_id del usuario autenticado
    current_tenant_id := (auth.jwt() ->> 'tenant_id')::uuid;
    
    SELECT COALESCE(SUM(total_amount), 0)
    INTO total_sales
    FROM orders
    WHERE order_date >= start_date
    AND order_date <= end_date
    AND status = 'completed'
    AND (current_tenant_id IS NULL OR tenant_id = current_tenant_id);
    
    RETURN total_sales;
END;
$$;


ALTER FUNCTION "public"."get_month_sales_total"("start_date" timestamp with time zone, "end_date" timestamp with time zone) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_user_tenant_id"() RETURNS "uuid"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT tenant_id 
  FROM public.user_tenants
  WHERE user_id = auth.uid()
    AND is_active = true
  LIMIT 1;
$$;


ALTER FUNCTION "public"."get_user_tenant_id"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."handle_new_user"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
    v_tenant_id UUID;
    v_tenant_name TEXT;
    v_tenant_slug TEXT;
    v_user_name TEXT;
BEGIN
    -- Get user name or default
    v_user_name := COALESCE(NEW.raw_user_meta_data->>'full_name', 'Usuario');

    -- Generate simple unique slug using UUID to avoid type casting issues
    v_tenant_name := 'Distribuidora ' || v_user_name;
    v_tenant_slug := 'dist-' || SUBSTRING(gen_random_uuid()::text from 1 for 18);

    -- Create tenant
    INSERT INTO public.tenants (name, slug, is_active, settings)
    VALUES (
        v_tenant_name,
        v_tenant_slug,
        true,
        '{"is_setup_complete": false}'::jsonb
    )
    RETURNING id INTO v_tenant_id;

    -- Associate user with their new tenant as admin
    INSERT INTO public.user_tenants (user_id, tenant_id, role, is_active)
    VALUES (NEW.id, v_tenant_id, 'admin', true);

    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."handle_new_user"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."is_tenant_admin"("check_tenant_id" "uuid") RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT EXISTS (
    SELECT 1 
    FROM public.user_tenants
    WHERE user_id = auth.uid()
      AND tenant_id = check_tenant_id
      AND role = 'admin'
      AND is_active = true
  );
$$;


ALTER FUNCTION "public"."is_tenant_admin"("check_tenant_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."process_sale_stock_deduction"("p_order_id" "uuid", "p_tenant_id" "uuid", "p_user_id" "uuid" DEFAULT NULL::"uuid") RETURNS TABLE("stock_id" "uuid", "stock_name" character varying, "deducted" numeric, "new_quantity" numeric, "is_low_stock" boolean)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_order_item RECORD;
    v_composition RECORD;
    v_stock RECORD;
    v_quantity_to_deduct NUMERIC;
    v_new_quantity NUMERIC;
    v_order_number VARCHAR;
BEGIN
    SELECT order_number INTO v_order_number FROM orders WHERE id = p_order_id;

    FOR v_order_item IN
        SELECT oi.product_id, oi.quantity, p.product_type, p.linked_stock_id
        FROM order_items oi
        JOIN products p ON p.id = oi.product_id
        WHERE oi.order_id = p_order_id
    LOOP
        IF v_order_item.product_type = 'composite' THEN
            FOR v_composition IN
                SELECT pc.stock_id, pc.factor, s.name as stock_name,
                       s.quantity, s.min_stock_level
                FROM product_composition pc
                JOIN stocks s ON s.id = pc.stock_id
                WHERE pc.product_id = v_order_item.product_id
                AND pc.tenant_id = p_tenant_id
            LOOP
                v_quantity_to_deduct := v_order_item.quantity * v_composition.factor;
                v_new_quantity := v_composition.quantity - v_quantity_to_deduct;

                UPDATE stocks
                SET quantity = v_new_quantity, updated_at = NOW()
                WHERE id = v_composition.stock_id;

                INSERT INTO stock_movements (
                    tenant_id, stock_id, movement_type, quantity,
                    quantity_before, quantity_after, reason,
                    reference_id, reference_type, user_id
                ) VALUES (
                    p_tenant_id, v_composition.stock_id, 'sale', -v_quantity_to_deduct,
                    v_composition.quantity, v_new_quantity,
                    'Venta orden #' || v_order_number,
                    p_order_id, 'order', p_user_id
                );

                stock_id := v_composition.stock_id;
                stock_name := v_composition.stock_name;
                deducted := v_quantity_to_deduct;
                new_quantity := v_new_quantity;
                is_low_stock := v_new_quantity <= v_composition.min_stock_level;
                RETURN NEXT;
            END LOOP;

        ELSIF v_order_item.linked_stock_id IS NOT NULL THEN
            SELECT s.* INTO v_stock
            FROM stocks s WHERE s.id = v_order_item.linked_stock_id;

            IF FOUND THEN
                v_quantity_to_deduct := v_order_item.quantity;
                v_new_quantity := v_stock.quantity - v_quantity_to_deduct;

                UPDATE stocks
                SET quantity = v_new_quantity, updated_at = NOW()
                WHERE id = v_order_item.linked_stock_id;

                INSERT INTO stock_movements (
                    tenant_id, stock_id, movement_type, quantity,
                    quantity_before, quantity_after, reason,
                    reference_id, reference_type, user_id
                ) VALUES (
                    p_tenant_id, v_order_item.linked_stock_id, 'sale', -v_quantity_to_deduct,
                    v_stock.quantity, v_new_quantity,
                    'Venta orden #' || v_order_number,
                    p_order_id, 'order', p_user_id
                );

                stock_id := v_order_item.linked_stock_id;
                stock_name := v_stock.name;
                deducted := v_quantity_to_deduct;
                new_quantity := v_new_quantity;
                is_low_stock := v_new_quantity <= v_stock.min_stock_level;
                RETURN NEXT;
            END IF;
        END IF;
    END LOOP;
END;
$$;


ALTER FUNCTION "public"."process_sale_stock_deduction"("p_order_id" "uuid", "p_tenant_id" "uuid", "p_user_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."sync_tenant_settings_to_customers_afip"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
DECLARE
    v_cuit text;
    v_certificate text;
    v_private_key text;
    v_email text;
BEGIN
    -- Extract values from new settings
    v_cuit := NEW.settings->>'company_cuit';
    v_certificate := NEW.settings->>'afip_certificate';
    v_private_key := NEW.settings->>'afip_certificate_private_key';
    v_email := NEW.email;

    -- Only proceed if we have a CUIT
    IF v_cuit IS NOT NULL AND v_cuit <> '' THEN
        -- Insert or update the customer record
        INSERT INTO customers_afip (
            tenant_id,
            nombre,
            email,
            telefono,
            direccion,
            cuit,
            certificado_encriptado,
            certificado_private_key_encriptada,
            created_at,
            updated_at
        ) VALUES (
            NEW.id,
            NEW.name,
            v_email,
            NEW.phone,
            NEW.address,
            v_cuit,
            v_certificate,
            v_private_key,
            NOW(),
            NOW()
        )
        ON CONFLICT (tenant_id, cuit)
        DO UPDATE SET
            nombre = EXCLUDED.nombre,
            email = EXCLUDED.email,
            telefono = EXCLUDED.telefono,
            direccion = EXCLUDED.direccion,
            certificado_encriptado = EXCLUDED.certificado_encriptado,
            certificado_private_key_encriptada = EXCLUDED.certificado_private_key_encriptada,
            updated_at = NOW();
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."sync_tenant_settings_to_customers_afip"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."update_order_payments_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."update_order_payments_updated_at"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."update_payment_methods_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."update_payment_methods_updated_at"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."update_product_composition_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."update_product_composition_updated_at"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."update_staff_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."update_staff_updated_at"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."update_stocks_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."update_stocks_updated_at"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."update_tables_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."update_tables_updated_at"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."update_unit_types_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."update_unit_types_updated_at"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."update_updated_at_column"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."update_updated_at_column"() OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."areas" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "tenant_id" "uuid" NOT NULL,
    "name" character varying(100) NOT NULL,
    "sort_order" integer DEFAULT 0,
    "is_active" boolean DEFAULT true,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "floor" character varying(50) DEFAULT 'Principal'::character varying,
    "parent_id" "uuid",
    "position_x" integer DEFAULT 0,
    "position_y" integer DEFAULT 0,
    "width" integer DEFAULT 2,
    "height" integer DEFAULT 2
);


ALTER TABLE "public"."areas" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."brands" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "name" character varying(100) NOT NULL,
    "description" "text",
    "logo_url" "text",
    "is_active" boolean DEFAULT true,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "tenant_id" "uuid"
);


ALTER TABLE "public"."brands" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."cash_register_closures" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "closure_date" timestamp with time zone DEFAULT "now"() NOT NULL,
    "user_id" "uuid",
    "user_email" "text",
    "total_amount" numeric(10,2) DEFAULT 0 NOT NULL,
    "order_count" integer DEFAULT 0 NOT NULL,
    "notes" "text",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "tenant_id" "uuid"
);


ALTER TABLE "public"."cash_register_closures" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."categories" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "name" character varying(100) NOT NULL,
    "description" "text",
    "image_url" "text",
    "is_active" boolean DEFAULT true,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "tenant_id" "uuid",
    "print_separately" boolean DEFAULT true
);


ALTER TABLE "public"."categories" OWNER TO "postgres";


COMMENT ON COLUMN "public"."categories"."print_separately" IS 'If POS has "Print tickets separated by category" enabled, a separate ticket will be printed for this category containing its related products';



CREATE TABLE IF NOT EXISTS "public"."customers" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "business_name" character varying(200) NOT NULL,
    "contact_name" character varying(100),
    "email" character varying(100),
    "phone" character varying(20),
    "address" "text",
    "city" character varying(100),
    "state" character varying(100),
    "postal_code" character varying(20),
    "country" character varying(100) DEFAULT 'Argentina'::character varying,
    "credit_limit" numeric(10,2) DEFAULT 0,
    "payment_terms" integer DEFAULT 0,
    "discount_percentage" numeric(5,2) DEFAULT 0,
    "is_active" boolean DEFAULT true,
    "notes" "text",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "vat_condition" character varying(50) DEFAULT 'consumidor_final'::character varying,
    "tenant_id" "uuid",
    "condicion_fiscal_id" integer DEFAULT 0,
    "price_list_id" "uuid" DEFAULT "gen_random_uuid"(),
    "document_type" integer,
    "document_number" character varying(20),
    CONSTRAINT "customers_document_number_digits_check" CHECK ((("document_number" IS NULL) OR (("document_number")::"text" ~ '^[0-9]{1,20}$'::"text"))),
    CONSTRAINT "customers_document_type_check" CHECK ((("document_type" IS NULL) OR ("document_type" = ANY (ARRAY[0, 80, 86, 87, 89, 90, 91, 92, 93, 94, 95, 96, 99]))))
);


ALTER TABLE "public"."customers" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."customers_afip" (
    "id" integer NOT NULL,
    "nombre" character varying(100) NOT NULL,
    "apellido" character varying(100) NOT NULL,
    "cuit" character varying(11) NOT NULL,
    "email" character varying(255) NOT NULL,
    "fecha_creacion" timestamp with time zone DEFAULT "now"(),
    "fecha_modificacion" timestamp with time zone,
    "tenant_id" "uuid"
);


ALTER TABLE "public"."customers_afip" OWNER TO "postgres";


CREATE SEQUENCE IF NOT EXISTS "public"."customers_afip_id_seq"
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE "public"."customers_afip_id_seq" OWNER TO "postgres";


ALTER SEQUENCE "public"."customers_afip_id_seq" OWNED BY "public"."customers_afip"."id";



CREATE TABLE IF NOT EXISTS "public"."fiscal_condition" (
    "id" integer NOT NULL,
    "name" character varying(255) NOT NULL,
    "id_afip" integer,
    "comp_clase" character varying(30)
);


ALTER TABLE "public"."fiscal_condition" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."fiscal_documents" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "fdoc_number" character varying(50) NOT NULL,
    "fdoc_date" timestamp with time zone DEFAULT "now"(),
    "fdoc_type" character varying(50) NOT NULL,
    "customer_id" "uuid" NOT NULL,
    "order_id" "uuid",
    "subtotal" numeric(10,2) DEFAULT 0,
    "tax_amount" numeric(10,2) DEFAULT 0,
    "total_amount" numeric(10,2) DEFAULT 0,
    "status" character varying(20) DEFAULT 'pending'::character varying,
    "cae" character varying(50),
    "cae_expiration" timestamp with time zone,
    "afip_response" "jsonb",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "tenant_id" "uuid",
    "punto_venta" integer,
    "fdoc_letter" character varying(1),
    "cae_expiration_date" timestamp with time zone,
    "punto_de_venta" integer,
    "tipo_comprobante" integer,
    "numero_comprobante" integer,
    CONSTRAINT "fiscal_documents_numero_comprobante_check" CHECK ((("numero_comprobante" >= 1) AND ("numero_comprobante" <= 9999999))),
    CONSTRAINT "fiscal_documents_punto_de_venta_check" CHECK ((("punto_de_venta" >= 1) AND ("punto_de_venta" <= 1000))),
    CONSTRAINT "fiscal_documents_tipo_comprobante_check" CHECK ((("tipo_comprobante" >= 1) AND ("tipo_comprobante" <= 100)))
);


ALTER TABLE "public"."fiscal_documents" OWNER TO "postgres";


COMMENT ON COLUMN "public"."fiscal_documents"."cae" IS 'CAE (Código de Autorización Electrónico) returned by AFIP';



COMMENT ON COLUMN "public"."fiscal_documents"."cae_expiration_date" IS 'CAE expiration date returned by AFIP';



COMMENT ON COLUMN "public"."fiscal_documents"."punto_de_venta" IS 'Punto de venta AFIP (1-1000)';



COMMENT ON COLUMN "public"."fiscal_documents"."tipo_comprobante" IS 'Tipo de comprobante AFIP (1-100), ver TipoComprobante enum';



COMMENT ON COLUMN "public"."fiscal_documents"."numero_comprobante" IS 'Numero de comprobante devuelto por AFIP (1-9999999)';



CREATE TABLE IF NOT EXISTS "public"."fiscal_documents_detail" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "fiscal_document_id" "uuid" NOT NULL,
    "tax_rate_type_id" integer,
    "tax_percentage" numeric(6,3) DEFAULT 0 NOT NULL,
    "base_amount" numeric(12,2) DEFAULT 0 NOT NULL,
    "tax_amount" numeric(12,2) DEFAULT 0 NOT NULL,
    "total_amount" numeric(12,2) DEFAULT 0 NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "tenant_id" "uuid",
    "order_item_id" "uuid",
    "product_id" "uuid",
    "product_name" "text",
    "quantity" numeric(12,3) DEFAULT 0 NOT NULL,
    "unit_price" numeric(12,2) DEFAULT 0 NOT NULL,
    "line_subtotal" numeric(12,2) DEFAULT 0 NOT NULL,
    "line_total" numeric(12,2) DEFAULT 0 NOT NULL
);


ALTER TABLE "public"."fiscal_documents_detail" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."order_items" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "order_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "quantity" numeric(10,4) DEFAULT 1 NOT NULL,
    "unit_price" numeric(10,2) NOT NULL,
    "discount_percentage" numeric(5,2) DEFAULT 0,
    "tax_rate" numeric(5,2) DEFAULT 0,
    "subtotal" numeric(10,2) NOT NULL,
    "notes" "text",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."order_items" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."order_payments" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "tenant_id" "uuid" NOT NULL,
    "order_id" "uuid" NOT NULL,
    "payment_method_id" "uuid" NOT NULL,
    "amount" numeric(10,2) NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    CONSTRAINT "order_payments_amount_check" CHECK (("amount" > (0)::numeric))
);


ALTER TABLE "public"."order_payments" OWNER TO "postgres";


COMMENT ON TABLE "public"."order_payments" IS 'Multiple payment methods per order support (mixed payments)';



COMMENT ON COLUMN "public"."order_payments"."amount" IS 'Amount paid with this specific payment method';



CREATE TABLE IF NOT EXISTS "public"."orders" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "order_number" character varying(50) NOT NULL,
    "customer_id" "uuid",
    "order_date" timestamp with time zone DEFAULT "now"(),
    "delivery_date" timestamp with time zone,
    "status" character varying(20) DEFAULT 'pending'::character varying,
    "subtotal" numeric(10,2) DEFAULT 0,
    "discount_amount" numeric(10,2) DEFAULT 0,
    "tax_amount" numeric(10,2) DEFAULT 0,
    "total_amount" numeric(10,2) DEFAULT 0,
    "notes" "text",
    "delivery_address" "text",
    "created_by" "uuid",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "tenant_id" "uuid",
    "table_id" "uuid",
    "order_mode" character varying(50) DEFAULT 'mostrador'::character varying,
    "payment_method_id" "uuid",
    "applied_price_list_id" "uuid" DEFAULT "gen_random_uuid"(),
    "applied_adjustment_value" double precision DEFAULT '0'::double precision,
    "discount_percent" numeric(10,2) DEFAULT 0,
    "waiter_id" "uuid"
);


ALTER TABLE "public"."orders" OWNER TO "postgres";


COMMENT ON COLUMN "public"."orders"."payment_method_id" IS 'DEPRECATED: Use order_payments table for payment methods. Kept for backward compatibility.';



COMMENT ON COLUMN "public"."orders"."discount_percent" IS 'Porcentaje de descuento aplicado al total del pedido';



CREATE TABLE IF NOT EXISTS "public"."payment_methods" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "tenant_id" "uuid" NOT NULL,
    "name" character varying(100) NOT NULL,
    "description" "text",
    "is_active" boolean DEFAULT true,
    "requires_reference" boolean DEFAULT false,
    "sort_order" integer DEFAULT 0,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "auto_invoice" boolean DEFAULT false NOT NULL,
    "icon" character varying(50)
);


ALTER TABLE "public"."payment_methods" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."product_composition" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "tenant_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "stock_id" "uuid" NOT NULL,
    "factor" numeric(10,4) DEFAULT 1.0 NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."product_composition" OWNER TO "postgres";


COMMENT ON TABLE "public"."product_composition" IS 'Bill of Materials - links products to their component stocks';



COMMENT ON COLUMN "public"."product_composition"."factor" IS 'Amount of stock consumed per unit of product sold (supports 4 decimals for weighable items)';



CREATE TABLE IF NOT EXISTS "public"."products" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "sku" character varying(50),
    "name" character varying(200) NOT NULL,
    "description" "text",
    "category_id" "uuid",
    "subcategory_id" "uuid",
    "brand_id" "uuid",
    "cost_price" numeric(10,2) DEFAULT 0 NOT NULL,
    "sale_price" numeric(10,2) DEFAULT 0 NOT NULL,
    "min_stock_level" integer DEFAULT 0,
    "unit_type" character varying(20) DEFAULT 'unit'::character varying,
    "units_per_package" integer DEFAULT 1,
    "image_url" "text",
    "additional_images" "text"[],
    "is_active" boolean DEFAULT true,
    "is_featured" boolean DEFAULT false,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "tenant_id" "uuid",
    "tax_rate" integer,
    "distributor_id" "uuid" DEFAULT "gen_random_uuid"(),
    "product_type" character varying(20) DEFAULT 'simple'::character varying,
    "linked_stock_id" "uuid",
    "allows_custom_quantity" boolean DEFAULT false
);


ALTER TABLE "public"."products" OWNER TO "postgres";


COMMENT ON COLUMN "public"."products"."product_type" IS 'simple = single stock item, composite = multiple stock items (recipe)';



COMMENT ON COLUMN "public"."products"."linked_stock_id" IS 'For simple products, direct link to their stock entry';



COMMENT ON COLUMN "public"."products"."allows_custom_quantity" IS 'When true, POS will prompt for custom quantity instead of incrementing by 1';



CREATE TABLE IF NOT EXISTS "public"."staff" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "tenant_id" "uuid" NOT NULL,
    "user_id" "uuid",
    "first_name" character varying(100) NOT NULL,
    "last_name" character varying(100),
    "email" character varying(255),
    "phone" character varying(50),
    "position" character varying(50) NOT NULL,
    "hire_date" "date" DEFAULT CURRENT_DATE,
    "is_active" boolean DEFAULT true,
    "notes" "text",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."staff" OWNER TO "postgres";


COMMENT ON TABLE "public"."staff" IS 'Employees of the restaurant (with or without system access)';



COMMENT ON COLUMN "public"."staff"."user_id" IS 'References auth.users - NULL if employee does not have system access';



COMMENT ON COLUMN "public"."staff"."position" IS 'Job position: waiter, cashier, cook, manager, host, bartender, cleaner';



COMMENT ON COLUMN "public"."staff"."is_active" IS 'Whether the employee is currently active (employed)';



CREATE TABLE IF NOT EXISTS "public"."stocks" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "tenant_id" "uuid" NOT NULL,
    "name" character varying(200) NOT NULL,
    "description" "text",
    "quantity" numeric(15,4) DEFAULT 0 NOT NULL,
    "min_stock_level" numeric(15,4) DEFAULT 0,
    "cost_price" numeric(10,2) DEFAULT 0,
    "is_active" boolean DEFAULT true,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "unit_type_code" character varying(10)
);


ALTER TABLE "public"."stocks" OWNER TO "postgres";


COMMENT ON TABLE "public"."stocks" IS 'Inventory items / raw materials with quantity tracking';



CREATE TABLE IF NOT EXISTS "public"."subcategories" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "category_id" "uuid" NOT NULL,
    "name" character varying(100) NOT NULL,
    "description" "text",
    "image_url" "text",
    "is_active" boolean DEFAULT true,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "tenant_id" "uuid"
);


ALTER TABLE "public"."subcategories" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."tables" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "tenant_id" "uuid" NOT NULL,
    "area_id" "uuid",
    "name" character varying(50) NOT NULL,
    "capacity" integer DEFAULT 4,
    "status" character varying(20) DEFAULT 'available'::character varying,
    "position_x" integer DEFAULT 0,
    "position_y" integer DEFAULT 0,
    "is_active" boolean DEFAULT true,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."tables" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."tax_rate_types" (
    "id" integer NOT NULL,
    "nombre" character varying(50) NOT NULL
);


ALTER TABLE "public"."tax_rate_types" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."tenants" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "name" character varying(200) NOT NULL,
    "slug" character varying(100) NOT NULL,
    "is_active" boolean DEFAULT true,
    "settings" "jsonb" DEFAULT '{}'::"jsonb",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "email" character varying(100),
    "phone" character varying(20),
    "address" "text",
    "subscription_status" character varying(20) DEFAULT 'active'::character varying,
    "subscription_plan" character varying(50) DEFAULT 'standard'::character varying,
    "billing_email" character varying(100)
);


ALTER TABLE "public"."tenants" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."user_tenants" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "tenant_id" "uuid" NOT NULL,
    "role" character varying(50) DEFAULT 'user'::character varying,
    "is_active" boolean DEFAULT true,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "staff_id" "uuid",
    "is_owner" boolean DEFAULT false
);


ALTER TABLE "public"."user_tenants" OWNER TO "postgres";


ALTER TABLE ONLY "public"."customers_afip" ALTER COLUMN "id" SET DEFAULT "nextval"('"public"."customers_afip_id_seq"'::"regclass");



ALTER TABLE ONLY "public"."areas"
    ADD CONSTRAINT "areas_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."brands"
    ADD CONSTRAINT "brands_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."cash_register_closures"
    ADD CONSTRAINT "cash_register_closures_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."categories"
    ADD CONSTRAINT "categories_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."customers_afip"
    ADD CONSTRAINT "clientes_cuit_key" UNIQUE ("cuit");



ALTER TABLE ONLY "public"."customers_afip"
    ADD CONSTRAINT "clientes_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."customers"
    ADD CONSTRAINT "customers_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."fiscal_condition"
    ADD CONSTRAINT "fiscal_condition_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."fiscal_documents_detail"
    ADD CONSTRAINT "fiscal_documents_detail_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."fiscal_documents"
    ADD CONSTRAINT "fiscal_documents_fdoc_number_tenant_key" UNIQUE ("fdoc_number", "tenant_id");



ALTER TABLE ONLY "public"."fiscal_documents"
    ADD CONSTRAINT "fiscal_documents_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."order_items"
    ADD CONSTRAINT "order_items_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."order_payments"
    ADD CONSTRAINT "order_payments_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."orders"
    ADD CONSTRAINT "orders_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."payment_methods"
    ADD CONSTRAINT "payment_methods_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."payment_methods"
    ADD CONSTRAINT "payment_methods_tenant_id_name_key" UNIQUE ("tenant_id", "name");



ALTER TABLE ONLY "public"."product_composition"
    ADD CONSTRAINT "product_composition_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."product_composition"
    ADD CONSTRAINT "product_composition_product_id_stock_id_key" UNIQUE ("product_id", "stock_id");



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."staff"
    ADD CONSTRAINT "staff_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."stock_movements"
    ADD CONSTRAINT "stock_movements_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."stocks"
    ADD CONSTRAINT "stocks_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."subcategories"
    ADD CONSTRAINT "subcategories_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."tables"
    ADD CONSTRAINT "tables_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."tax_rate_types"
    ADD CONSTRAINT "tax_rate_types_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."tenants"
    ADD CONSTRAINT "tenants_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."tenants"
    ADD CONSTRAINT "tenants_slug_key" UNIQUE ("slug");



ALTER TABLE ONLY "public"."user_tenants"
    ADD CONSTRAINT "user_tenants_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."user_tenants"
    ADD CONSTRAINT "user_tenants_user_id_tenant_id_key" UNIQUE ("user_id", "tenant_id");



CREATE INDEX "idx_areas_parent_id" ON "public"."areas" USING "btree" ("parent_id");



CREATE INDEX "idx_areas_tenant_id" ON "public"."areas" USING "btree" ("tenant_id");



CREATE INDEX "idx_brands_tenant_id" ON "public"."brands" USING "btree" ("tenant_id");



CREATE INDEX "idx_cash_closures_date_desc" ON "public"."cash_register_closures" USING "btree" ("tenant_id", "closure_date" DESC);



CREATE INDEX "idx_cash_register_closures_date" ON "public"."cash_register_closures" USING "btree" ("closure_date" DESC);



CREATE INDEX "idx_cash_register_closures_user_id" ON "public"."cash_register_closures" USING "btree" ("user_id");



CREATE INDEX "idx_categories_tenant_id" ON "public"."categories" USING "btree" ("tenant_id");



CREATE INDEX "idx_clientes_cuit" ON "public"."customers_afip" USING "btree" ("cuit");



CREATE INDEX "idx_clientes_email" ON "public"."customers_afip" USING "btree" ("email");



CREATE INDEX "idx_customers_active" ON "public"."customers" USING "btree" ("is_active");



CREATE INDEX "idx_customers_email" ON "public"."customers" USING "btree" ("email");



CREATE INDEX "idx_customers_name_text" ON "public"."customers" USING "gin" ("to_tsvector"('"spanish"'::"regconfig", ("business_name")::"text"));



CREATE INDEX "idx_customers_tenant_id" ON "public"."customers" USING "btree" ("tenant_id");



CREATE INDEX "idx_fdoc_detail_fiscal_document_id" ON "public"."fiscal_documents_detail" USING "btree" ("fiscal_document_id");



CREATE INDEX "idx_fdoc_detail_order_item_id" ON "public"."fiscal_documents_detail" USING "btree" ("order_item_id");



CREATE INDEX "idx_fdoc_detail_product_id" ON "public"."fiscal_documents_detail" USING "btree" ("product_id");



CREATE INDEX "idx_fdoc_detail_tax_rate_type_id" ON "public"."fiscal_documents_detail" USING "btree" ("tax_rate_type_id");



CREATE INDEX "idx_fdoc_detail_tenant_id" ON "public"."fiscal_documents_detail" USING "btree" ("tenant_id");



CREATE INDEX "idx_fiscal_documents_customer_id" ON "public"."fiscal_documents" USING "btree" ("customer_id");



CREATE INDEX "idx_fiscal_documents_fdoc_date" ON "public"."fiscal_documents" USING "btree" ("fdoc_date");



CREATE INDEX "idx_fiscal_documents_order_id" ON "public"."fiscal_documents" USING "btree" ("order_id");



CREATE INDEX "idx_fiscal_documents_status" ON "public"."fiscal_documents" USING "btree" ("status");



CREATE INDEX "idx_order_items_order_id" ON "public"."order_items" USING "btree" ("order_id");



CREATE INDEX "idx_order_items_product_id" ON "public"."order_items" USING "btree" ("product_id");



CREATE INDEX "idx_order_payments_method" ON "public"."order_payments" USING "btree" ("payment_method_id");



CREATE INDEX "idx_order_payments_order" ON "public"."order_payments" USING "btree" ("order_id");



CREATE INDEX "idx_order_payments_tenant" ON "public"."order_payments" USING "btree" ("tenant_id");



CREATE INDEX "idx_orders_created_by" ON "public"."orders" USING "btree" ("created_by");



CREATE INDEX "idx_orders_customer_id" ON "public"."orders" USING "btree" ("customer_id");



CREATE INDEX "idx_orders_date" ON "public"."orders" USING "btree" ("order_date");



CREATE INDEX "idx_orders_payment_method" ON "public"."orders" USING "btree" ("payment_method_id");



CREATE INDEX "idx_orders_status" ON "public"."orders" USING "btree" ("status");



CREATE INDEX "idx_orders_table_id" ON "public"."orders" USING "btree" ("table_id");



CREATE INDEX "idx_orders_tenant_id" ON "public"."orders" USING "btree" ("tenant_id");



CREATE INDEX "idx_orders_waiter_id" ON "public"."orders" USING "btree" ("waiter_id");



CREATE INDEX "idx_payment_methods_active" ON "public"."payment_methods" USING "btree" ("tenant_id", "is_active");



CREATE INDEX "idx_payment_methods_tenant" ON "public"."payment_methods" USING "btree" ("tenant_id");



CREATE INDEX "idx_product_composition_product" ON "public"."product_composition" USING "btree" ("product_id");



CREATE INDEX "idx_product_composition_stock" ON "public"."product_composition" USING "btree" ("stock_id");



CREATE INDEX "idx_product_composition_tenant" ON "public"."product_composition" USING "btree" ("tenant_id");



CREATE INDEX "idx_products_active" ON "public"."products" USING "btree" ("is_active");



CREATE INDEX "idx_products_brand_id" ON "public"."products" USING "btree" ("brand_id");



CREATE INDEX "idx_products_category_id" ON "public"."products" USING "btree" ("category_id");



CREATE INDEX "idx_products_linked_stock" ON "public"."products" USING "btree" ("linked_stock_id");



CREATE INDEX "idx_products_sku" ON "public"."products" USING "btree" ("sku");



CREATE INDEX "idx_products_sku_text" ON "public"."products" USING "gin" ("to_tsvector"('"spanish"'::"regconfig", ("sku")::"text"));



CREATE INDEX "idx_products_subcategory_id" ON "public"."products" USING "btree" ("subcategory_id");



CREATE INDEX "idx_products_tenant_id" ON "public"."products" USING "btree" ("tenant_id");



CREATE INDEX "idx_staff_is_active" ON "public"."staff" USING "btree" ("is_active");



CREATE INDEX "idx_staff_position" ON "public"."staff" USING "btree" ("position");



CREATE INDEX "idx_staff_tenant_id" ON "public"."staff" USING "btree" ("tenant_id");



CREATE INDEX "idx_staff_user_id" ON "public"."staff" USING "btree" ("user_id");



CREATE INDEX "idx_stock_movements_date" ON "public"."stock_movements" USING "btree" ("created_at" DESC);



CREATE INDEX "idx_stock_movements_reference" ON "public"."stock_movements" USING "btree" ("reference_id", "reference_type");



CREATE INDEX "idx_stock_movements_stock" ON "public"."stock_movements" USING "btree" ("stock_id");



CREATE INDEX "idx_stock_movements_tenant" ON "public"."stock_movements" USING "btree" ("tenant_id");



CREATE INDEX "idx_stocks_active" ON "public"."stocks" USING "btree" ("tenant_id", "is_active");



CREATE INDEX "idx_stocks_low_stock" ON "public"."stocks" USING "btree" ("tenant_id") WHERE ("is_active" = true);



CREATE INDEX "idx_stocks_tenant" ON "public"."stocks" USING "btree" ("tenant_id");



CREATE INDEX "idx_subcategories_category_id" ON "public"."subcategories" USING "btree" ("category_id");



CREATE INDEX "idx_subcategories_tenant_id" ON "public"."subcategories" USING "btree" ("tenant_id");



CREATE INDEX "idx_tables_area_id" ON "public"."tables" USING "btree" ("area_id");



CREATE INDEX "idx_tables_tenant_id" ON "public"."tables" USING "btree" ("tenant_id");



CREATE INDEX "idx_tenants_active" ON "public"."tenants" USING "btree" ("is_active");



CREATE INDEX "idx_tenants_slug" ON "public"."tenants" USING "btree" ("slug");



CREATE INDEX "idx_user_tenants_tenant_id" ON "public"."user_tenants" USING "btree" ("tenant_id");



CREATE INDEX "idx_user_tenants_user" ON "public"."user_tenants" USING "btree" ("user_id");



CREATE UNIQUE INDEX "products_sku_unique_idx" ON "public"."products" USING "btree" ("sku") WHERE ("sku" IS NOT NULL);



CREATE UNIQUE INDEX "uq_fiscal_condition_id_afip" ON "public"."fiscal_condition" USING "btree" ("id_afip");



CREATE OR REPLACE TRIGGER "areas_updated_at" BEFORE UPDATE ON "public"."areas" FOR EACH ROW EXECUTE FUNCTION "public"."update_tables_updated_at"();



CREATE OR REPLACE TRIGGER "order_payments_updated_at" BEFORE UPDATE ON "public"."order_payments" FOR EACH ROW EXECUTE FUNCTION "public"."update_order_payments_updated_at"();



CREATE OR REPLACE TRIGGER "payment_methods_updated_at" BEFORE UPDATE ON "public"."payment_methods" FOR EACH ROW EXECUTE FUNCTION "public"."update_payment_methods_updated_at"();



CREATE OR REPLACE TRIGGER "product_composition_updated_at" BEFORE UPDATE ON "public"."product_composition" FOR EACH ROW EXECUTE FUNCTION "public"."update_product_composition_updated_at"();



CREATE OR REPLACE TRIGGER "set_tenant_id_areas" BEFORE INSERT ON "public"."areas" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id"();



CREATE OR REPLACE TRIGGER "set_tenant_id_brands" BEFORE INSERT ON "public"."brands" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id"();



CREATE OR REPLACE TRIGGER "set_tenant_id_cash_register_closures" BEFORE INSERT ON "public"."cash_register_closures" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id"();



CREATE OR REPLACE TRIGGER "set_tenant_id_categories" BEFORE INSERT ON "public"."categories" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id"();



CREATE OR REPLACE TRIGGER "set_tenant_id_customers" BEFORE INSERT ON "public"."customers" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id"();



CREATE OR REPLACE TRIGGER "set_tenant_id_fiscal_documents" BEFORE INSERT ON "public"."fiscal_documents" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id"();



CREATE OR REPLACE TRIGGER "set_tenant_id_fiscal_documents_detail" BEFORE INSERT ON "public"."fiscal_documents_detail" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id"();



CREATE OR REPLACE TRIGGER "set_tenant_id_order_payments" BEFORE INSERT ON "public"."order_payments" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id_order_payments"();



CREATE OR REPLACE TRIGGER "set_tenant_id_orders" BEFORE INSERT ON "public"."orders" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id"();



CREATE OR REPLACE TRIGGER "set_tenant_id_payment_methods" BEFORE INSERT ON "public"."payment_methods" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id_payment_methods"();



CREATE OR REPLACE TRIGGER "set_tenant_id_product_composition" BEFORE INSERT ON "public"."product_composition" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id_product_composition"();



CREATE OR REPLACE TRIGGER "set_tenant_id_products" BEFORE INSERT ON "public"."products" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id"();



CREATE OR REPLACE TRIGGER "set_tenant_id_stock_movements" BEFORE INSERT ON "public"."stock_movements" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id_stock_movements"();



CREATE OR REPLACE TRIGGER "set_tenant_id_stocks" BEFORE INSERT ON "public"."stocks" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id_stocks"();



CREATE OR REPLACE TRIGGER "set_tenant_id_subcategories" BEFORE INSERT ON "public"."subcategories" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id"();



CREATE OR REPLACE TRIGGER "set_tenant_id_tables" BEFORE INSERT ON "public"."tables" FOR EACH ROW EXECUTE FUNCTION "public"."auto_set_tenant_id"();



CREATE OR REPLACE TRIGGER "staff_updated_at" BEFORE UPDATE ON "public"."staff" FOR EACH ROW EXECUTE FUNCTION "public"."update_staff_updated_at"();



CREATE OR REPLACE TRIGGER "stocks_updated_at" BEFORE UPDATE ON "public"."stocks" FOR EACH ROW EXECUTE FUNCTION "public"."update_stocks_updated_at"();



CREATE OR REPLACE TRIGGER "tables_updated_at" BEFORE UPDATE ON "public"."tables" FOR EACH ROW EXECUTE FUNCTION "public"."update_tables_updated_at"();



CREATE OR REPLACE TRIGGER "update_brands_updated_at" BEFORE UPDATE ON "public"."brands" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_categories_updated_at" BEFORE UPDATE ON "public"."categories" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_customers_updated_at" BEFORE UPDATE ON "public"."customers" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_fiscal_documents_detail_updated_at" BEFORE UPDATE ON "public"."fiscal_documents_detail" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_fiscal_documents_updated_at" BEFORE UPDATE ON "public"."fiscal_documents" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_order_items_updated_at" BEFORE UPDATE ON "public"."order_items" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_orders_updated_at" BEFORE UPDATE ON "public"."orders" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_products_updated_at" BEFORE UPDATE ON "public"."products" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_subcategories_updated_at" BEFORE UPDATE ON "public"."subcategories" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



ALTER TABLE ONLY "public"."areas"
    ADD CONSTRAINT "areas_parent_id_fkey" FOREIGN KEY ("parent_id") REFERENCES "public"."areas"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."areas"
    ADD CONSTRAINT "areas_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."brands"
    ADD CONSTRAINT "brands_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."cash_register_closures"
    ADD CONSTRAINT "cash_register_closures_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."cash_register_closures"
    ADD CONSTRAINT "cash_register_closures_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."categories"
    ADD CONSTRAINT "categories_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."customers_afip"
    ADD CONSTRAINT "customers_afip_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id");



ALTER TABLE ONLY "public"."customers"
    ADD CONSTRAINT "customers_condicion_fiscal_id_fkey" FOREIGN KEY ("condicion_fiscal_id") REFERENCES "public"."fiscal_condition"("id");



ALTER TABLE ONLY "public"."customers"
    ADD CONSTRAINT "customers_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."fiscal_documents"
    ADD CONSTRAINT "fiscal_documents_customer_id_fkey" FOREIGN KEY ("customer_id") REFERENCES "public"."customers"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."fiscal_documents_detail"
    ADD CONSTRAINT "fiscal_documents_detail_fiscal_document_id_fkey" FOREIGN KEY ("fiscal_document_id") REFERENCES "public"."fiscal_documents"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."fiscal_documents_detail"
    ADD CONSTRAINT "fiscal_documents_detail_order_item_id_fkey" FOREIGN KEY ("order_item_id") REFERENCES "public"."order_items"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."fiscal_documents_detail"
    ADD CONSTRAINT "fiscal_documents_detail_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "public"."products"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."fiscal_documents_detail"
    ADD CONSTRAINT "fiscal_documents_detail_tax_rate_type_id_fkey" FOREIGN KEY ("tax_rate_type_id") REFERENCES "public"."tax_rate_types"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."fiscal_documents_detail"
    ADD CONSTRAINT "fiscal_documents_detail_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."fiscal_documents"
    ADD CONSTRAINT "fiscal_documents_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "public"."orders"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."fiscal_documents"
    ADD CONSTRAINT "fiscal_documents_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."order_items"
    ADD CONSTRAINT "order_items_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "public"."orders"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."order_items"
    ADD CONSTRAINT "order_items_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "public"."products"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."order_payments"
    ADD CONSTRAINT "order_payments_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "public"."orders"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."order_payments"
    ADD CONSTRAINT "order_payments_payment_method_id_fkey" FOREIGN KEY ("payment_method_id") REFERENCES "public"."payment_methods"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."order_payments"
    ADD CONSTRAINT "order_payments_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."orders"
    ADD CONSTRAINT "orders_created_by_fkey" FOREIGN KEY ("created_by") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."orders"
    ADD CONSTRAINT "orders_customer_id_fkey" FOREIGN KEY ("customer_id") REFERENCES "public"."customers"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."orders"
    ADD CONSTRAINT "orders_payment_method_id_fkey" FOREIGN KEY ("payment_method_id") REFERENCES "public"."payment_methods"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."orders"
    ADD CONSTRAINT "orders_table_id_fkey" FOREIGN KEY ("table_id") REFERENCES "public"."tables"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."orders"
    ADD CONSTRAINT "orders_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."orders"
    ADD CONSTRAINT "orders_waiter_id_fkey" FOREIGN KEY ("waiter_id") REFERENCES "public"."staff"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."payment_methods"
    ADD CONSTRAINT "payment_methods_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_composition"
    ADD CONSTRAINT "product_composition_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "public"."products"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_composition"
    ADD CONSTRAINT "product_composition_stock_id_fkey" FOREIGN KEY ("stock_id") REFERENCES "public"."stocks"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."product_composition"
    ADD CONSTRAINT "product_composition_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_brand_id_fkey" FOREIGN KEY ("brand_id") REFERENCES "public"."brands"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "public"."categories"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_subcategory_id_fkey" FOREIGN KEY ("subcategory_id") REFERENCES "public"."subcategories"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_tax_rate_fkey" FOREIGN KEY ("tax_rate") REFERENCES "public"."tax_rate_types"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."staff"
    ADD CONSTRAINT "staff_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."staff"
    ADD CONSTRAINT "staff_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."stock_movements"
    ADD CONSTRAINT "stock_movements_stock_id_fkey" FOREIGN KEY ("stock_id") REFERENCES "public"."stocks"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."stock_movements"
    ADD CONSTRAINT "stock_movements_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."stock_movements"
    ADD CONSTRAINT "stock_movements_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."stocks"
    ADD CONSTRAINT "stocks_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."subcategories"
    ADD CONSTRAINT "subcategories_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "public"."categories"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."subcategories"
    ADD CONSTRAINT "subcategories_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."tables"
    ADD CONSTRAINT "tables_area_id_fkey" FOREIGN KEY ("area_id") REFERENCES "public"."areas"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."tables"
    ADD CONSTRAINT "tables_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."user_tenants"
    ADD CONSTRAINT "user_tenants_staff_id_fkey" FOREIGN KEY ("staff_id") REFERENCES "public"."staff"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."user_tenants"
    ADD CONSTRAINT "user_tenants_tenant_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "public"."tenants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."user_tenants"
    ADD CONSTRAINT "user_tenants_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



CREATE POLICY "Admins can add users to tenants" ON "public"."user_tenants" FOR INSERT WITH CHECK ("public"."is_tenant_admin"("tenant_id"));



CREATE POLICY "Admins can delete tenants" ON "public"."tenants" FOR DELETE USING ((EXISTS ( SELECT 1
   FROM "public"."user_tenants"
  WHERE (("user_tenants"."user_id" = "auth"."uid"()) AND (("user_tenants"."role")::"text" = 'admin'::"text")))));



CREATE POLICY "Admins can insert tenants" ON "public"."tenants" FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM "public"."user_tenants"
  WHERE (("user_tenants"."user_id" = "auth"."uid"()) AND (("user_tenants"."role")::"text" = 'admin'::"text")))));



CREATE POLICY "Admins can remove users from tenants" ON "public"."user_tenants" FOR DELETE USING ("public"."is_tenant_admin"("tenant_id"));



CREATE POLICY "Admins can update tenants" ON "public"."tenants" FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM "public"."user_tenants"
  WHERE (("user_tenants"."user_id" = "auth"."uid"()) AND (("user_tenants"."role")::"text" = 'admin'::"text")))));



CREATE POLICY "Admins can update user tenants" ON "public"."user_tenants" FOR UPDATE USING ("public"."is_tenant_admin"("tenant_id")) WITH CHECK ("public"."is_tenant_admin"("tenant_id"));



CREATE POLICY "Allow auth admin to read user tenants" ON "public"."user_tenants" FOR SELECT TO "supabase_auth_admin" USING (true);



CREATE POLICY "Enable delete for authenticated users" ON "public"."fiscal_condition" FOR DELETE USING (("auth"."role"() = 'authenticated'::"text"));



CREATE POLICY "Enable delete for authenticated users" ON "public"."tax_rate_types" FOR DELETE USING (("auth"."role"() = 'authenticated'::"text"));



CREATE POLICY "Enable insert for authenticated users" ON "public"."fiscal_condition" FOR INSERT WITH CHECK (("auth"."role"() = 'authenticated'::"text"));



CREATE POLICY "Enable insert for authenticated users" ON "public"."tax_rate_types" FOR INSERT WITH CHECK (("auth"."role"() = 'authenticated'::"text"));



CREATE POLICY "Enable read access for all users" ON "public"."fiscal_condition" FOR SELECT USING (true);



CREATE POLICY "Enable read access for all users" ON "public"."tax_rate_types" FOR SELECT USING (true);



CREATE POLICY "Enable update for authenticated users" ON "public"."fiscal_condition" FOR UPDATE USING (("auth"."role"() = 'authenticated'::"text"));



CREATE POLICY "Enable update for authenticated users" ON "public"."tax_rate_types" FOR UPDATE USING (("auth"."role"() = 'authenticated'::"text"));



CREATE POLICY "Tenant access policy" ON "public"."tenants" FOR SELECT USING ((("id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))) OR (EXISTS ( SELECT 1
   FROM "public"."user_tenants"
  WHERE (("user_tenants"."user_id" = "auth"."uid"()) AND (("user_tenants"."role")::"text" = 'admin'::"text"))))));



CREATE POLICY "Users can delete order payments from their tenant" ON "public"."order_payments" FOR DELETE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can delete payment methods from their tenant" ON "public"."payment_methods" FOR DELETE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can delete product_composition from their tenant" ON "public"."product_composition" FOR DELETE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can delete staff from their tenant" ON "public"."staff" FOR DELETE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can delete stocks from their tenant" ON "public"."stocks" FOR DELETE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can insert order payments for their tenant" ON "public"."order_payments" FOR INSERT WITH CHECK (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can insert payment methods for their tenant" ON "public"."payment_methods" FOR INSERT WITH CHECK (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can insert product_composition for their tenant" ON "public"."product_composition" FOR INSERT WITH CHECK (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can insert staff to their tenant" ON "public"."staff" FOR INSERT WITH CHECK (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can insert stock_movements for their tenant" ON "public"."stock_movements" FOR INSERT WITH CHECK (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can insert stocks for their tenant" ON "public"."stocks" FOR INSERT WITH CHECK (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can update order payments from their tenant" ON "public"."order_payments" FOR UPDATE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can update payment methods from their tenant" ON "public"."payment_methods" FOR UPDATE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can update product_composition from their tenant" ON "public"."product_composition" FOR UPDATE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can update staff from their tenant" ON "public"."staff" FOR UPDATE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can update stocks from their tenant" ON "public"."stocks" FOR UPDATE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can view order payments from their tenant" ON "public"."order_payments" FOR SELECT USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can view payment methods from their tenant" ON "public"."payment_methods" FOR SELECT USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can view product_composition from their tenant" ON "public"."product_composition" FOR SELECT USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can view staff from their tenant" ON "public"."staff" FOR SELECT USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can view stock_movements from their tenant" ON "public"."stock_movements" FOR SELECT USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can view stocks from their tenant" ON "public"."stocks" FOR SELECT USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE ("user_tenants"."user_id" = "auth"."uid"()))));



CREATE POLICY "Users can view tenant associations" ON "public"."user_tenants" FOR SELECT USING (("user_id" = "auth"."uid"()));



ALTER TABLE "public"."areas" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "areas_delete_policy" ON "public"."areas" FOR DELETE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE (("user_tenants"."user_id" = "auth"."uid"()) AND ("user_tenants"."is_active" = true)))));



CREATE POLICY "areas_insert_policy" ON "public"."areas" FOR INSERT WITH CHECK (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE (("user_tenants"."user_id" = "auth"."uid"()) AND ("user_tenants"."is_active" = true)))));



CREATE POLICY "areas_select_policy" ON "public"."areas" FOR SELECT USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE (("user_tenants"."user_id" = "auth"."uid"()) AND ("user_tenants"."is_active" = true)))));



CREATE POLICY "areas_update_policy" ON "public"."areas" FOR UPDATE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE (("user_tenants"."user_id" = "auth"."uid"()) AND ("user_tenants"."is_active" = true)))));



ALTER TABLE "public"."brands" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."cash_register_closures" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."categories" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."customers" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."customers_afip" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."fiscal_condition" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."fiscal_documents" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."fiscal_documents_detail" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."order_items" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."order_payments" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."orders" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."payment_methods" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."product_composition" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."products" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."staff" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."stock_movements" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."stocks" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."subcategories" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."tables" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "tables_delete_policy" ON "public"."tables" FOR DELETE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE (("user_tenants"."user_id" = "auth"."uid"()) AND ("user_tenants"."is_active" = true)))));



CREATE POLICY "tables_insert_policy" ON "public"."tables" FOR INSERT WITH CHECK (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE (("user_tenants"."user_id" = "auth"."uid"()) AND ("user_tenants"."is_active" = true)))));



CREATE POLICY "tables_select_policy" ON "public"."tables" FOR SELECT USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE (("user_tenants"."user_id" = "auth"."uid"()) AND ("user_tenants"."is_active" = true)))));



CREATE POLICY "tables_update_policy" ON "public"."tables" FOR UPDATE USING (("tenant_id" IN ( SELECT "user_tenants"."tenant_id"
   FROM "public"."user_tenants"
  WHERE (("user_tenants"."user_id" = "auth"."uid"()) AND ("user_tenants"."is_active" = true)))));



ALTER TABLE "public"."tax_rate_types" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "tenant_isolation_delete" ON "public"."brands" FOR DELETE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_delete" ON "public"."cash_register_closures" FOR DELETE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_delete" ON "public"."categories" FOR DELETE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_delete" ON "public"."customers" FOR DELETE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_delete" ON "public"."fiscal_documents" FOR DELETE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_delete" ON "public"."fiscal_documents_detail" FOR DELETE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_delete" ON "public"."order_items" FOR DELETE USING ((EXISTS ( SELECT 1
   FROM "public"."orders"
  WHERE (("orders"."id" = "order_items"."order_id") AND ("orders"."tenant_id" = "public"."get_user_tenant_id"())))));



CREATE POLICY "tenant_isolation_delete" ON "public"."orders" FOR DELETE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_delete" ON "public"."products" FOR DELETE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_delete" ON "public"."subcategories" FOR DELETE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_insert" ON "public"."brands" FOR INSERT WITH CHECK (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_insert" ON "public"."cash_register_closures" FOR INSERT WITH CHECK (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_insert" ON "public"."categories" FOR INSERT WITH CHECK (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_insert" ON "public"."customers" FOR INSERT WITH CHECK (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_insert" ON "public"."fiscal_documents" FOR INSERT WITH CHECK (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_insert" ON "public"."fiscal_documents_detail" FOR INSERT WITH CHECK (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_insert" ON "public"."order_items" FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM "public"."orders"
  WHERE (("orders"."id" = "order_items"."order_id") AND ("orders"."tenant_id" = "public"."get_user_tenant_id"())))));



CREATE POLICY "tenant_isolation_insert" ON "public"."orders" FOR INSERT WITH CHECK (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_insert" ON "public"."products" FOR INSERT WITH CHECK (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_insert" ON "public"."subcategories" FOR INSERT WITH CHECK (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_select" ON "public"."brands" FOR SELECT USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_select" ON "public"."cash_register_closures" FOR SELECT USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_select" ON "public"."categories" FOR SELECT USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_select" ON "public"."customers" FOR SELECT USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_select" ON "public"."fiscal_documents" FOR SELECT USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_select" ON "public"."fiscal_documents_detail" FOR SELECT USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_select" ON "public"."order_items" FOR SELECT USING ((EXISTS ( SELECT 1
   FROM "public"."orders"
  WHERE (("orders"."id" = "order_items"."order_id") AND ("orders"."tenant_id" = "public"."get_user_tenant_id"())))));



CREATE POLICY "tenant_isolation_select" ON "public"."orders" FOR SELECT USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_select" ON "public"."products" FOR SELECT USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_select" ON "public"."subcategories" FOR SELECT USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_update" ON "public"."brands" FOR UPDATE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_update" ON "public"."cash_register_closures" FOR UPDATE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_update" ON "public"."categories" FOR UPDATE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_update" ON "public"."customers" FOR UPDATE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_update" ON "public"."fiscal_documents" FOR UPDATE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_update" ON "public"."fiscal_documents_detail" FOR UPDATE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_update" ON "public"."order_items" FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM "public"."orders"
  WHERE (("orders"."id" = "order_items"."order_id") AND ("orders"."tenant_id" = "public"."get_user_tenant_id"())))));



CREATE POLICY "tenant_isolation_update" ON "public"."orders" FOR UPDATE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_update" ON "public"."products" FOR UPDATE USING (("tenant_id" = "public"."get_user_tenant_id"()));



CREATE POLICY "tenant_isolation_update" ON "public"."subcategories" FOR UPDATE USING (("tenant_id" = "public"."get_user_tenant_id"()));



ALTER TABLE "public"."tenants" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."user_tenants" ENABLE ROW LEVEL SECURITY;




ALTER PUBLICATION "supabase_realtime" OWNER TO "postgres";


GRANT USAGE ON SCHEMA "public" TO "postgres";
GRANT USAGE ON SCHEMA "public" TO "anon";
GRANT USAGE ON SCHEMA "public" TO "authenticated";
GRANT USAGE ON SCHEMA "public" TO "service_role";
GRANT USAGE ON SCHEMA "public" TO "supabase_auth_admin";

























































































































































GRANT ALL ON TABLE "public"."stock_movements" TO "anon";
GRANT ALL ON TABLE "public"."stock_movements" TO "authenticated";
GRANT ALL ON TABLE "public"."stock_movements" TO "service_role";



GRANT ALL ON FUNCTION "public"."adjust_stock"("p_stock_id" "uuid", "p_new_quantity" numeric, "p_reason" "text", "p_user_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."adjust_stock"("p_stock_id" "uuid", "p_new_quantity" numeric, "p_reason" "text", "p_user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."adjust_stock"("p_stock_id" "uuid", "p_new_quantity" numeric, "p_reason" "text", "p_user_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."auto_set_tenant_id"() TO "anon";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id"() TO "service_role";



GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_order_payments"() TO "anon";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_order_payments"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_order_payments"() TO "service_role";



GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_payment_methods"() TO "anon";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_payment_methods"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_payment_methods"() TO "service_role";



GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_product_composition"() TO "anon";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_product_composition"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_product_composition"() TO "service_role";



GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_stock_movements"() TO "anon";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_stock_movements"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_stock_movements"() TO "service_role";



GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_stocks"() TO "anon";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_stocks"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_stocks"() TO "service_role";



GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_unit_types"() TO "anon";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_unit_types"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."auto_set_tenant_id_unit_types"() TO "service_role";



REVOKE ALL ON FUNCTION "public"."custom_access_token_hook"("event" "jsonb") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."custom_access_token_hook"("event" "jsonb") TO "service_role";
GRANT ALL ON FUNCTION "public"."custom_access_token_hook"("event" "jsonb") TO "supabase_auth_admin";



GRANT ALL ON FUNCTION "public"."get_cash_register_session_total"("last_closure_date" timestamp with time zone) TO "anon";
GRANT ALL ON FUNCTION "public"."get_cash_register_session_total"("last_closure_date" timestamp with time zone) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_cash_register_session_total"("last_closure_date" timestamp with time zone) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_month_orders_count"("start_date" timestamp with time zone, "end_date" timestamp with time zone) TO "anon";
GRANT ALL ON FUNCTION "public"."get_month_orders_count"("start_date" timestamp with time zone, "end_date" timestamp with time zone) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_month_orders_count"("start_date" timestamp with time zone, "end_date" timestamp with time zone) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_month_sales_total"("start_date" timestamp with time zone, "end_date" timestamp with time zone) TO "anon";
GRANT ALL ON FUNCTION "public"."get_month_sales_total"("start_date" timestamp with time zone, "end_date" timestamp with time zone) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_month_sales_total"("start_date" timestamp with time zone, "end_date" timestamp with time zone) TO "service_role";



GRANT ALL ON FUNCTION "public"."get_user_tenant_id"() TO "anon";
GRANT ALL ON FUNCTION "public"."get_user_tenant_id"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_user_tenant_id"() TO "service_role";



GRANT ALL ON FUNCTION "public"."handle_new_user"() TO "anon";
GRANT ALL ON FUNCTION "public"."handle_new_user"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."handle_new_user"() TO "service_role";



GRANT ALL ON FUNCTION "public"."is_tenant_admin"("check_tenant_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."is_tenant_admin"("check_tenant_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."is_tenant_admin"("check_tenant_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."process_sale_stock_deduction"("p_order_id" "uuid", "p_tenant_id" "uuid", "p_user_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."process_sale_stock_deduction"("p_order_id" "uuid", "p_tenant_id" "uuid", "p_user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."process_sale_stock_deduction"("p_order_id" "uuid", "p_tenant_id" "uuid", "p_user_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."sync_tenant_settings_to_customers_afip"() TO "anon";
GRANT ALL ON FUNCTION "public"."sync_tenant_settings_to_customers_afip"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."sync_tenant_settings_to_customers_afip"() TO "service_role";



GRANT ALL ON FUNCTION "public"."update_order_payments_updated_at"() TO "anon";
GRANT ALL ON FUNCTION "public"."update_order_payments_updated_at"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."update_order_payments_updated_at"() TO "service_role";



GRANT ALL ON FUNCTION "public"."update_payment_methods_updated_at"() TO "anon";
GRANT ALL ON FUNCTION "public"."update_payment_methods_updated_at"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."update_payment_methods_updated_at"() TO "service_role";



GRANT ALL ON FUNCTION "public"."update_product_composition_updated_at"() TO "anon";
GRANT ALL ON FUNCTION "public"."update_product_composition_updated_at"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."update_product_composition_updated_at"() TO "service_role";



GRANT ALL ON FUNCTION "public"."update_staff_updated_at"() TO "anon";
GRANT ALL ON FUNCTION "public"."update_staff_updated_at"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."update_staff_updated_at"() TO "service_role";



GRANT ALL ON FUNCTION "public"."update_stocks_updated_at"() TO "anon";
GRANT ALL ON FUNCTION "public"."update_stocks_updated_at"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."update_stocks_updated_at"() TO "service_role";



GRANT ALL ON FUNCTION "public"."update_tables_updated_at"() TO "anon";
GRANT ALL ON FUNCTION "public"."update_tables_updated_at"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."update_tables_updated_at"() TO "service_role";



GRANT ALL ON FUNCTION "public"."update_unit_types_updated_at"() TO "anon";
GRANT ALL ON FUNCTION "public"."update_unit_types_updated_at"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."update_unit_types_updated_at"() TO "service_role";



GRANT ALL ON FUNCTION "public"."update_updated_at_column"() TO "anon";
GRANT ALL ON FUNCTION "public"."update_updated_at_column"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."update_updated_at_column"() TO "service_role";


















GRANT ALL ON TABLE "public"."areas" TO "anon";
GRANT ALL ON TABLE "public"."areas" TO "authenticated";
GRANT ALL ON TABLE "public"."areas" TO "service_role";



GRANT ALL ON TABLE "public"."brands" TO "anon";
GRANT ALL ON TABLE "public"."brands" TO "authenticated";
GRANT ALL ON TABLE "public"."brands" TO "service_role";



GRANT ALL ON TABLE "public"."cash_register_closures" TO "anon";
GRANT ALL ON TABLE "public"."cash_register_closures" TO "authenticated";
GRANT ALL ON TABLE "public"."cash_register_closures" TO "service_role";



GRANT ALL ON TABLE "public"."categories" TO "anon";
GRANT ALL ON TABLE "public"."categories" TO "authenticated";
GRANT ALL ON TABLE "public"."categories" TO "service_role";



GRANT ALL ON TABLE "public"."customers" TO "anon";
GRANT ALL ON TABLE "public"."customers" TO "authenticated";
GRANT ALL ON TABLE "public"."customers" TO "service_role";



GRANT ALL ON TABLE "public"."customers_afip" TO "anon";
GRANT ALL ON TABLE "public"."customers_afip" TO "authenticated";
GRANT ALL ON TABLE "public"."customers_afip" TO "service_role";



GRANT ALL ON SEQUENCE "public"."customers_afip_id_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."customers_afip_id_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."customers_afip_id_seq" TO "service_role";



GRANT ALL ON TABLE "public"."fiscal_condition" TO "anon";
GRANT ALL ON TABLE "public"."fiscal_condition" TO "authenticated";
GRANT ALL ON TABLE "public"."fiscal_condition" TO "service_role";



GRANT ALL ON TABLE "public"."fiscal_documents" TO "anon";
GRANT ALL ON TABLE "public"."fiscal_documents" TO "authenticated";
GRANT ALL ON TABLE "public"."fiscal_documents" TO "service_role";



GRANT ALL ON TABLE "public"."fiscal_documents_detail" TO "anon";
GRANT ALL ON TABLE "public"."fiscal_documents_detail" TO "authenticated";
GRANT ALL ON TABLE "public"."fiscal_documents_detail" TO "service_role";



GRANT ALL ON TABLE "public"."order_items" TO "anon";
GRANT ALL ON TABLE "public"."order_items" TO "authenticated";
GRANT ALL ON TABLE "public"."order_items" TO "service_role";



GRANT ALL ON TABLE "public"."order_payments" TO "anon";
GRANT ALL ON TABLE "public"."order_payments" TO "authenticated";
GRANT ALL ON TABLE "public"."order_payments" TO "service_role";



GRANT ALL ON TABLE "public"."orders" TO "anon";
GRANT ALL ON TABLE "public"."orders" TO "authenticated";
GRANT ALL ON TABLE "public"."orders" TO "service_role";



GRANT ALL ON TABLE "public"."payment_methods" TO "anon";
GRANT ALL ON TABLE "public"."payment_methods" TO "authenticated";
GRANT ALL ON TABLE "public"."payment_methods" TO "service_role";



GRANT ALL ON TABLE "public"."product_composition" TO "anon";
GRANT ALL ON TABLE "public"."product_composition" TO "authenticated";
GRANT ALL ON TABLE "public"."product_composition" TO "service_role";



GRANT ALL ON TABLE "public"."products" TO "anon";
GRANT ALL ON TABLE "public"."products" TO "authenticated";
GRANT ALL ON TABLE "public"."products" TO "service_role";



GRANT ALL ON TABLE "public"."staff" TO "anon";
GRANT ALL ON TABLE "public"."staff" TO "authenticated";
GRANT ALL ON TABLE "public"."staff" TO "service_role";



GRANT ALL ON TABLE "public"."stocks" TO "anon";
GRANT ALL ON TABLE "public"."stocks" TO "authenticated";
GRANT ALL ON TABLE "public"."stocks" TO "service_role";



GRANT ALL ON TABLE "public"."subcategories" TO "anon";
GRANT ALL ON TABLE "public"."subcategories" TO "authenticated";
GRANT ALL ON TABLE "public"."subcategories" TO "service_role";



GRANT ALL ON TABLE "public"."tables" TO "anon";
GRANT ALL ON TABLE "public"."tables" TO "authenticated";
GRANT ALL ON TABLE "public"."tables" TO "service_role";



GRANT ALL ON TABLE "public"."tax_rate_types" TO "anon";
GRANT ALL ON TABLE "public"."tax_rate_types" TO "authenticated";
GRANT ALL ON TABLE "public"."tax_rate_types" TO "service_role";



GRANT ALL ON TABLE "public"."tenants" TO "anon";
GRANT ALL ON TABLE "public"."tenants" TO "authenticated";
GRANT ALL ON TABLE "public"."tenants" TO "service_role";



GRANT ALL ON TABLE "public"."user_tenants" TO "anon";
GRANT ALL ON TABLE "public"."user_tenants" TO "authenticated";
GRANT ALL ON TABLE "public"."user_tenants" TO "service_role";
GRANT ALL ON TABLE "public"."user_tenants" TO "supabase_auth_admin";









ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "service_role";































