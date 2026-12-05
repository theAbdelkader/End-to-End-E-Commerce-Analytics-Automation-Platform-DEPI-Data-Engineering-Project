-- ============================================================
-- DATA WAREHOUSE DDL
-- ============================================================
CREATE SCHEMA IF NOT EXISTS warehouse;
-- 1. Geolocation Dimension (Role-Playing Base Table)
CREATE TABLE IF NOT EXISTS warehouse.dim_geolocation (
    geo_key SERIAL PRIMARY KEY,
    zip_code_prefix VARCHAR(10) NOT NULL UNIQUE,
    city VARCHAR(100),
    state VARCHAR(10)
);
-- 2. Customers Dimension
CREATE TABLE IF NOT EXISTS warehouse.dim_customers (
    customer_key SERIAL PRIMARY KEY,
    customer_id VARCHAR(50) NOT NULL UNIQUE,
    customer_unique_id VARCHAR(50) NOT NULL
);
-- 3. Products Dimension
CREATE TABLE IF NOT EXISTS warehouse.dim_products (
    product_key SERIAL PRIMARY KEY,
    product_id VARCHAR(50) NOT NULL UNIQUE,
    category_name_en VARCHAR(100),
    category_name_pt VARCHAR(100),
    product_weight_g NUMERIC(10, 2),
    product_length_cm NUMERIC(10, 2),
    product_height_cm NUMERIC(10, 2),
    product_width_cm NUMERIC(10, 2)
);
-- 4. Sellers Dimension
CREATE TABLE IF NOT EXISTS warehouse.dim_sellers (
    seller_key SERIAL PRIMARY KEY,
    seller_id VARCHAR(50) NOT NULL UNIQUE
);
-- 5. Date Dimension
CREATE TABLE IF NOT EXISTS warehouse.dim_date (
    date_key INT PRIMARY KEY,
    full_date DATE NOT NULL UNIQUE,
    year INT,
    quarter INT,
    month INT,
    month_name VARCHAR(20),
    day INT,
    day_of_week INT,
    day_name VARCHAR(20)
);
-- 6. Fact Table: Order Items (With Role-Playing Geo Keys)
CREATE TABLE IF NOT EXISTS warehouse.fact_order_items (
    fact_id BIGSERIAL PRIMARY KEY,
    customer_key INT REFERENCES warehouse.dim_customers(customer_key),
    product_key INT REFERENCES warehouse.dim_products(product_key),
    seller_key INT REFERENCES warehouse.dim_sellers(seller_key),
    purchase_date_key INT REFERENCES warehouse.dim_date(date_key),
    customer_geo_key INT REFERENCES warehouse.dim_geolocation(geo_key),
    seller_geo_key INT REFERENCES warehouse.dim_geolocation(geo_key),
    order_id VARCHAR(50),
    order_item_id INT,
    order_status VARCHAR(50),
    price NUMERIC(10, 2),
    freight_value NUMERIC(10, 2),
    review_score INT
);