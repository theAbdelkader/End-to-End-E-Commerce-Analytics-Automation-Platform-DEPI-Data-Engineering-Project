-- ============================================================
-- 03_populate_warehouse.sql
-- Loads the cleaned Olist data into the Data Warehouse.
--
-- IMPORTANT:
-- This is a FULL RELOAD script. It clears the existing rows in
-- the six warehouse tables before loading them again.
-- Run only when a full warehouse reload is intended.
-- It does not modify the cleaned schema.
-- ============================================================

BEGIN;

-- Clear the fact table first, then dimensions.
-- All referenced tables are included, so CASCADE is not required.
TRUNCATE TABLE
    warehouse.fact_order_items,
    warehouse.dim_customers,
    warehouse.dim_products,
    warehouse.dim_sellers,
    warehouse.dim_geolocation,
    warehouse.dim_date
RESTART IDENTITY;

-- 1. Date dimension
-- Covers the actual purchase-date range in the cleaned orders table.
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
SELECT
    TO_CHAR(calendar_date, 'YYYYMMDD')::INT AS date_key,
    calendar_date::DATE AS full_date,
    EXTRACT(YEAR FROM calendar_date)::INT AS year,
    EXTRACT(QUARTER FROM calendar_date)::INT AS quarter,
    EXTRACT(MONTH FROM calendar_date)::INT AS month,
    TO_CHAR(calendar_date, 'Month') AS month_name,
    EXTRACT(DAY FROM calendar_date)::INT AS day,
    EXTRACT(ISODOW FROM calendar_date)::INT AS day_of_week,
    TO_CHAR(calendar_date, 'Day') AS day_name
FROM generate_series(
    (SELECT MIN(order_purchase_timestamp)::DATE FROM cleaned.stg_orders),
    (SELECT MAX(order_purchase_timestamp)::DATE FROM cleaned.stg_orders),
    INTERVAL '1 day'
) AS calendar_date;

-- 2. Customer dimension
INSERT INTO warehouse.dim_customers (
    customer_id,
    customer_unique_id,
    zip_code_prefix,
    city,
    state
)
SELECT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
FROM cleaned.stg_customers;

-- 3. Product dimension
INSERT INTO warehouse.dim_products (
    product_id,
    category_name_pt,
    category_name_en,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm
)
SELECT
    product_id,
    product_category_name_pt,
    product_category_name_en,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm
FROM cleaned.stg_products;

-- 4. Seller dimension
INSERT INTO warehouse.dim_sellers (
    seller_id,
    zip_code_prefix,
    city,
    state
)
SELECT
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state
FROM cleaned.stg_sellers;

-- 5. Geolocation dimension
INSERT INTO warehouse.dim_geolocation (
    zip_code_prefix,
    latitude,
    longitude,
    city,
    state
)
SELECT
    zip_code_prefix,
    latitude,
    longitude,
    city,
    state
FROM cleaned.stg_geolocation;

-- 6. Order-item fact table
-- Reviews are aggregated to one row per order to avoid multiplying
-- order-item rows when an order has more than one review.
-- Payment values are intentionally not included here because they
-- are order-level amounts and would be duplicated across order items.
INSERT INTO warehouse.fact_order_items (
    order_id,
    order_item_id,
    customer_key,
    product_key,
    seller_key,
    purchase_date_key,
    order_status,
    price,
    freight_value,
    review_score
)
SELECT
    oi.order_id,
    oi.order_item_id,
    c.customer_key,
    p.product_key,
    s.seller_key,
    d.date_key,
    o.order_status,
    oi.price,
    oi.freight_value,
    r.review_score
FROM cleaned.stg_order_items AS oi
JOIN cleaned.stg_orders AS o
    ON oi.order_id = o.order_id
JOIN warehouse.dim_customers AS c
    ON o.customer_id = c.customer_id
JOIN warehouse.dim_products AS p
    ON oi.product_id = p.product_id
JOIN warehouse.dim_sellers AS s
    ON oi.seller_id = s.seller_id
JOIN warehouse.dim_date AS d
    ON o.order_purchase_timestamp::DATE = d.full_date
LEFT JOIN (
    SELECT
        order_id,
        AVG(review_score)::INT AS review_score
    FROM cleaned.stg_order_reviews
    GROUP BY order_id
) AS r
    ON oi.order_id = r.order_id;

COMMIT;
