-- ============================================================
-- DATA WAREHOUSE POPULATION (ETL LOAD INTO STAR SCHEMA)
-- ============================================================
-- 1. Populate dim_geolocation
INSERT INTO warehouse.dim_geolocation (zip_code_prefix, city, state)
SELECT DISTINCT ON (zip_code_prefix::VARCHAR) zip_code_prefix::VARCHAR,
    INITCAP(city),
    UPPER(state)
FROM cleaned.stg_geolocation
ORDER BY zip_code_prefix::VARCHAR;
-- 2. Populate dim_customers
INSERT INTO warehouse.dim_customers (customer_id, customer_unique_id)
SELECT DISTINCT customer_id,
    customer_unique_id
FROM cleaned.stg_customers;
-- 3. Populate dim_products
INSERT INTO warehouse.dim_products (
        product_id,
        category_name_en,
        category_name_pt,
        product_weight_g,
        product_length_cm,
        product_height_cm,
        product_width_cm
    )
SELECT DISTINCT product_id,
    COALESCE(product_category_name_en, 'N/A') AS category_name_en,
    COALESCE(product_category_name_pt, 'N/A') AS category_name_pt,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm
FROM cleaned.stg_products;
-- 4. Populate dim_sellers
INSERT INTO warehouse.dim_sellers (seller_id)
SELECT DISTINCT seller_id
FROM cleaned.stg_sellers;
-- 5. Populate dim_date
INSERT INTO warehouse.dim_date (
        date_key,
        full_date,
        year,
        quarter,
        month,
        month_name,
        day,
        day_of_week,
        day_name
    )
SELECT DISTINCT TO_CHAR(order_purchase_timestamp::date, 'YYYYMMDD')::INT AS date_key,
    order_purchase_timestamp::date AS full_date,
    EXTRACT(
        YEAR
        FROM order_purchase_timestamp::date
    )::INT AS year,
    EXTRACT(
        QUARTER
        FROM order_purchase_timestamp::date
    )::INT AS quarter,
    EXTRACT(
        MONTH
        FROM order_purchase_timestamp::date
    )::INT AS month,
    TO_CHAR(order_purchase_timestamp::date, 'Month') AS month_name,
    EXTRACT(
        DAY
        FROM order_purchase_timestamp::date
    )::INT AS day,
    EXTRACT(
        ISODOW
        FROM order_purchase_timestamp::date
    )::INT AS day_of_week,
    TO_CHAR(order_purchase_timestamp::date, 'Day') AS day_name
FROM cleaned.stg_orders;
-- 6. Populate fact_order_items (With Role-Playing Geolocation Joins & Explicit Type Casting)
INSERT INTO warehouse.fact_order_items (
        customer_key,
        product_key,
        seller_key,
        purchase_date_key,
        customer_geo_key,
        seller_geo_key,
        order_id,
        order_item_id,
        order_status,
        price,
        freight_value,
        review_score
    )
SELECT c.customer_key,
    p.product_key,
    s.seller_key,
    d.date_key,
    geo_cust.geo_key AS customer_geo_key,
    geo_sell.geo_key AS seller_geo_key,
    i.order_id,
    i.order_item_id,
    o.order_status,
    i.price,
    i.freight_value,
    r.review_score
FROM cleaned.stg_order_items i
    JOIN cleaned.stg_orders o ON i.order_id = o.order_id
    LEFT JOIN warehouse.dim_customers c ON o.customer_id = c.customer_id
    LEFT JOIN warehouse.dim_products p ON i.product_id = p.product_id
    LEFT JOIN warehouse.dim_sellers s ON i.seller_id = s.seller_id
    LEFT JOIN warehouse.dim_date d ON o.order_purchase_timestamp::date = d.full_date
    LEFT JOIN cleaned.stg_customers raw_c ON o.customer_id = raw_c.customer_id
    LEFT JOIN warehouse.dim_geolocation geo_cust ON raw_c.customer_zip_code_prefix::VARCHAR = geo_cust.zip_code_prefix::VARCHAR
    LEFT JOIN cleaned.stg_sellers raw_s ON i.seller_id = raw_s.seller_id
    LEFT JOIN warehouse.dim_geolocation geo_sell ON raw_s.seller_zip_code_prefix::VARCHAR = geo_sell.zip_code_prefix::VARCHAR
    LEFT JOIN cleaned.stg_order_reviews r ON o.order_id = r.order_id;