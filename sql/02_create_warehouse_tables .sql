-- 02_create_warehouse_tables.sql
-- Creates the Data Warehouse star-schema tables.
-- Safe to re-run: does not drop or truncate existing tables or data.

BEGIN;

CREATE SCHEMA IF NOT EXISTS warehouse;

CREATE TABLE IF NOT EXISTS warehouse.dim_customers (
    customer_key SERIAL PRIMARY KEY,
    customer_id VARCHAR(50) NOT NULL,
    customer_unique_id VARCHAR(50),
    zip_code_prefix INT,
    city VARCHAR(100),
    state VARCHAR(10),
    CONSTRAINT uq_dim_customers_customer_id UNIQUE (customer_id)
);

CREATE TABLE IF NOT EXISTS warehouse.dim_products (
    product_key SERIAL PRIMARY KEY,
    product_id VARCHAR(50) NOT NULL,
    category_name_pt VARCHAR(100),
    category_name_en VARCHAR(100),
    product_weight_g NUMERIC,
    product_length_cm NUMERIC,
    product_height_cm NUMERIC,
    product_width_cm NUMERIC,
    CONSTRAINT uq_dim_products_product_id UNIQUE (product_id)
);

CREATE TABLE IF NOT EXISTS warehouse.dim_sellers (
    seller_key SERIAL PRIMARY KEY,
    seller_id VARCHAR(50) NOT NULL,
    zip_code_prefix INT,
    city VARCHAR(100),
    state VARCHAR(10),
    CONSTRAINT uq_dim_sellers_seller_id UNIQUE (seller_id)
);

CREATE TABLE IF NOT EXISTS warehouse.dim_geolocation (
    geo_key SERIAL PRIMARY KEY,
    zip_code_prefix INT NOT NULL,
    latitude NUMERIC(10,6),
    longitude NUMERIC(10,6),
    city VARCHAR(100),
    state VARCHAR(10),
    CONSTRAINT uq_dim_geolocation_zip_code_prefix UNIQUE (zip_code_prefix)
);

CREATE TABLE IF NOT EXISTS warehouse.dim_date (
    date_key INT PRIMARY KEY,
    full_date DATE NOT NULL,
    year INT,
    quarter INT,
    month INT,
    month_name VARCHAR(20),
    day INT,
    day_of_week INT,
    day_name VARCHAR(20),
    CONSTRAINT uq_dim_date_full_date UNIQUE (full_date)
);

CREATE TABLE IF NOT EXISTS warehouse.fact_order_items (
    fact_id BIGSERIAL PRIMARY KEY,
    order_id VARCHAR(50) NOT NULL,
    order_item_id INT NOT NULL,
    customer_key INT NOT NULL REFERENCES warehouse.dim_customers(customer_key),
    product_key INT NOT NULL REFERENCES warehouse.dim_products(product_key),
    seller_key INT NOT NULL REFERENCES warehouse.dim_sellers(seller_key),
    purchase_date_key INT NOT NULL REFERENCES warehouse.dim_date(date_key),
    order_status VARCHAR(20),
    price NUMERIC(10,2),
    freight_value NUMERIC(10,2),
    review_score INT,
    CONSTRAINT uq_fact_order_items_order_item UNIQUE (order_id, order_item_id)
);

-- Add the natural-key uniqueness constraints to tables that may already exist.
-- Duplicate-safe: skips a constraint if it is already present by name.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_dim_customers_customer_id'
                   AND conrelid = 'warehouse.dim_customers'::regclass) THEN
        ALTER TABLE warehouse.dim_customers
            ADD CONSTRAINT uq_dim_customers_customer_id UNIQUE (customer_id);
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_dim_products_product_id'
                   AND conrelid = 'warehouse.dim_products'::regclass) THEN
        ALTER TABLE warehouse.dim_products
            ADD CONSTRAINT uq_dim_products_product_id UNIQUE (product_id);
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_dim_sellers_seller_id'
                   AND conrelid = 'warehouse.dim_sellers'::regclass) THEN
        ALTER TABLE warehouse.dim_sellers
            ADD CONSTRAINT uq_dim_sellers_seller_id UNIQUE (seller_id);
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_dim_geolocation_zip_code_prefix'
                   AND conrelid = 'warehouse.dim_geolocation'::regclass) THEN
        ALTER TABLE warehouse.dim_geolocation
            ADD CONSTRAINT uq_dim_geolocation_zip_code_prefix UNIQUE (zip_code_prefix);
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_dim_date_full_date'
                   AND conrelid = 'warehouse.dim_date'::regclass) THEN
        ALTER TABLE warehouse.dim_date
            ADD CONSTRAINT uq_dim_date_full_date UNIQUE (full_date);
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_fact_order_items_order_item'
                   AND conrelid = 'warehouse.fact_order_items'::regclass) THEN
        ALTER TABLE warehouse.fact_order_items
            ADD CONSTRAINT uq_fact_order_items_order_item UNIQUE (order_id, order_item_id);
    END IF;
END $$;

COMMIT;
