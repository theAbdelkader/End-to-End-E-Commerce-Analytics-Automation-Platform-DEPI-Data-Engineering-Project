-- Run in ecommerce_analytics, not postgres. Fresh setup only.
-- Creates schemas, tables, constraints, partitions, indexes and views.
-- No data loading. Existing warehouse tables are protected by the guard.
BEGIN;
DO $$ BEGIN
 IF current_database() <> 'ecommerce_analytics' THEN RAISE EXCEPTION 'Connect to ecommerce_analytics first'; END IF;
 IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname IN ('cleaned','warehouse','analytics')) THEN RAISE EXCEPTION 'Project tables already exist; setup is for a fresh database only'; END IF;
END $$;
CREATE SCHEMA IF NOT EXISTS etl_control;
CREATE TABLE IF NOT EXISTS etl_control.run_log (run_id bigserial PRIMARY KEY, started_at timestamptz DEFAULT now(), finished_at timestamptz, status text NOT NULL);


-- SECTION: 01_schema/01_cleaned_tables.sql
CREATE SCHEMA IF NOT EXISTS cleaned;

CREATE TABLE IF NOT EXISTS cleaned.customers (
  customer_id TEXT, customer_unique_id TEXT, customer_zip_code_prefix INT,
  customer_city TEXT, customer_state TEXT);

CREATE TABLE IF NOT EXISTS cleaned.geolocation (
  zip_code_prefix INT, latitude NUMERIC, longitude NUMERIC, city TEXT, state TEXT);

CREATE TABLE IF NOT EXISTS cleaned.products (
  product_id TEXT, product_category_name_pt TEXT, product_category_name_en TEXT,
  product_name_length INT, product_description_length INT, product_photos_qty INT,
  product_weight_g NUMERIC, product_length_cm NUMERIC,
  product_height_cm NUMERIC, product_width_cm NUMERIC);

CREATE TABLE IF NOT EXISTS cleaned.sellers (
  seller_id TEXT, seller_zip_code_prefix INT, seller_city TEXT, seller_state TEXT);

CREATE TABLE IF NOT EXISTS cleaned.orders (
  order_id TEXT, customer_id TEXT, order_status TEXT,
  order_purchase_timestamp TIMESTAMP, order_approved_at TIMESTAMP,
  order_delivered_carrier_date TIMESTAMP, order_delivered_customer_date TIMESTAMP,
  order_estimated_delivery_date TIMESTAMP);

CREATE TABLE IF NOT EXISTS cleaned.order_items (
  order_id TEXT, order_item_id INT, product_id TEXT, seller_id TEXT,
  shipping_limit_date TIMESTAMP, price NUMERIC(10,2), freight_value NUMERIC(10,2));

CREATE TABLE IF NOT EXISTS cleaned.order_payments (
  order_id TEXT, payment_sequential INT, payment_type TEXT,
  payment_installments INT, payment_value NUMERIC(10,2));

CREATE TABLE IF NOT EXISTS cleaned.order_reviews (
  review_id TEXT, order_id TEXT, review_score INT,
  review_comment_title TEXT, review_comment_message TEXT,
  review_creation_date TIMESTAMP, review_answer_timestamp TIMESTAMP);

-- SECTION: 01_schema/02_warehouse_tables.sql
-- ============================================================
-- Warehouse schema and physical design
-- Star schema DDL with:
--   * NOT NULL foreign keys + "Unknown" members (key = -1)
--   * CHECK constraints on measures
--   * the fact grain enforced with a UNIQUE constraint
--   * the fact table RANGE-partitioned by purchase_date_key (one partition per year)
--   * an ETL run log table for monitoring and recovery
-- Safe to re-run: it drops and recreates the warehouse tables.
-- ============================================================
CREATE SCHEMA IF NOT EXISTS warehouse;

DROP TABLE IF EXISTS warehouse.fact_order_items CASCADE;
DROP TABLE IF EXISTS warehouse.dim_geolocation, warehouse.dim_customers,
                     warehouse.dim_products, warehouse.dim_sellers,
                     warehouse.dim_date CASCADE;

-- 1. Geolocation dimension (role-playing: customer location and seller location)
CREATE TABLE warehouse.dim_geolocation (
    geo_key          INT          PRIMARY KEY,
    zip_code_prefix  VARCHAR(10)  NOT NULL UNIQUE,
    city             VARCHAR(100),
    state            VARCHAR(10)
);

-- 2. Customers dimension
CREATE TABLE warehouse.dim_customers (
    customer_key        INT         PRIMARY KEY,
    customer_id         VARCHAR(50) NOT NULL UNIQUE,
    customer_unique_id  VARCHAR(50) NOT NULL
);

-- 3. Products dimension
CREATE TABLE warehouse.dim_products (
    product_key        INT          PRIMARY KEY,
    product_id         VARCHAR(50)  NOT NULL UNIQUE,
    category_name_en   VARCHAR(100) NOT NULL,
    category_name_pt   VARCHAR(100) NOT NULL,
    product_weight_g   NUMERIC(10,2) CHECK (product_weight_g  >= 0),
    product_length_cm  NUMERIC(10,2) CHECK (product_length_cm >= 0),
    product_height_cm  NUMERIC(10,2) CHECK (product_height_cm >= 0),
    product_width_cm   NUMERIC(10,2) CHECK (product_width_cm  >= 0)
);

-- 4. Sellers dimension
CREATE TABLE warehouse.dim_sellers (
    seller_key  INT         PRIMARY KEY,
    seller_id   VARCHAR(50) NOT NULL UNIQUE
);

-- 5. Date dimension (smart key YYYYMMDD, full continuous calendar)
CREATE TABLE warehouse.dim_date (
    date_key     INT         PRIMARY KEY,
    full_date    DATE        NOT NULL UNIQUE,
    year         INT         NOT NULL,
    quarter      INT         NOT NULL CHECK (quarter BETWEEN 1 AND 4),
    month        INT         NOT NULL CHECK (month BETWEEN 1 AND 12),
    month_name   VARCHAR(20) NOT NULL,
    day          INT         NOT NULL CHECK (day BETWEEN 1 AND 31),
    day_of_week  INT         NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
    day_name     VARCHAR(20) NOT NULL,
    is_weekend   BOOLEAN     NOT NULL,
    CHECK (date_key = TO_CHAR(full_date, 'YYYYMMDD')::INT)
);

-- 6. Fact table, partitioned by purchase date (RANGE on the smart date key)
--    In PostgreSQL every PRIMARY KEY / UNIQUE constraint on a partitioned table
--    must include the partition key, so purchase_date_key is part of both.
CREATE TABLE warehouse.fact_order_items (
    fact_id            BIGSERIAL,
    customer_key       INT NOT NULL REFERENCES warehouse.dim_customers(customer_key),
    product_key        INT NOT NULL REFERENCES warehouse.dim_products(product_key),
    seller_key         INT NOT NULL REFERENCES warehouse.dim_sellers(seller_key),
    purchase_date_key  INT NOT NULL REFERENCES warehouse.dim_date(date_key),
    customer_geo_key   INT NOT NULL REFERENCES warehouse.dim_geolocation(geo_key),
    seller_geo_key     INT NOT NULL REFERENCES warehouse.dim_geolocation(geo_key),
    order_id           VARCHAR(50)   NOT NULL,
    order_item_id      INT           NOT NULL CHECK (order_item_id > 0),
    order_status       VARCHAR(50)   NOT NULL,
    price              NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    freight_value      NUMERIC(10,2) NOT NULL CHECK (freight_value >= 0),
    review_score       INT           CHECK (review_score BETWEEN 1 AND 5),  -- NULL = no review
    PRIMARY KEY (fact_id, purchase_date_key),
    CONSTRAINT uq_fact_grain UNIQUE (order_id, order_item_id, purchase_date_key)
) PARTITION BY RANGE (purchase_date_key);

CREATE TABLE warehouse.fact_order_items_2016 PARTITION OF warehouse.fact_order_items
    FOR VALUES FROM (20160101) TO (20170101);
CREATE TABLE warehouse.fact_order_items_2017 PARTITION OF warehouse.fact_order_items
    FOR VALUES FROM (20170101) TO (20180101);
CREATE TABLE warehouse.fact_order_items_2018 PARTITION OF warehouse.fact_order_items
    FOR VALUES FROM (20180101) TO (20190101);
-- Safety net: any date outside the defined years lands here instead of failing the load
CREATE TABLE warehouse.fact_order_items_default PARTITION OF warehouse.fact_order_items DEFAULT;



-- SECTION: 02_performance/01_indexes_and_statistics.sql
-- ============================================================
-- Warehouse indexes and statistics
-- Indexes on the partitioned fact are created on the parent table;
-- PostgreSQL creates a matching index on every partition automatically.
--
-- Indexes intentionally omitted as redundant or low-selectivity:
--   idx_dim_geo_zip, idx_dim_date_full_date -> the UNIQUE constraints already create these indexes
--   idx_fact_order_id   -> covered by uq_fact_grain (order_id is its leading column)
--   idx_fact_order_status -> very low cardinality (7 values in the fact, ~98% 'delivered'), the planner ignores it
-- ============================================================

-- 1. Foreign key indexes on the fact (joins and filters from each dimension)
--    PostgreSQL does NOT index foreign keys automatically.
--    purchase_date_key is not indexed separately: the partitions already split by date,
--    and it is the last column of the primary key.
CREATE INDEX IF NOT EXISTS idx_fact_customer_key    ON warehouse.fact_order_items (customer_key);
CREATE INDEX IF NOT EXISTS idx_fact_product_key     ON warehouse.fact_order_items (product_key);
CREATE INDEX IF NOT EXISTS idx_fact_seller_key      ON warehouse.fact_order_items (seller_key);
CREATE INDEX IF NOT EXISTS idx_fact_customer_geo_key ON warehouse.fact_order_items (customer_geo_key);
CREATE INDEX IF NOT EXISTS idx_fact_seller_geo_key  ON warehouse.fact_order_items (seller_geo_key);

-- 2. Slicer column on a dimension
CREATE INDEX IF NOT EXISTS idx_dim_products_category ON warehouse.dim_products (category_name_en);
CREATE INDEX IF NOT EXISTS idx_dim_geo_state         ON warehouse.dim_geolocation (state);

-- 3. Refresh planner statistics after the bulk load
ANALYZE warehouse.dim_customers;
ANALYZE warehouse.dim_products;
ANALYZE warehouse.dim_sellers;
ANALYZE warehouse.dim_geolocation;
ANALYZE warehouse.dim_date;
ANALYZE warehouse.fact_order_items;


-- SECTION: 03_analytics/01_reporting_views.sql
-- ============================================================
-- 06_create_analytics_views.sql
-- Semantic & Reporting Layer (schema: analytics) for Power BI.
-- Run AFTER 02_create_warehouse_tables.sql and Apache Hop warehouse pipelines
-- (since DROP ... CASCADE in 02 drops dependent views).
-- ============================================================
CREATE SCHEMA IF NOT EXISTS analytics;
-- 1. Master Denormalized Sales View (Item Grain - One Big Table)
CREATE OR REPLACE VIEW analytics.vw_sales_obt AS
SELECT f.fact_id,
    f.order_id,
    f.order_item_id,
    f.order_status,
    -- Date attributes
    d.full_date AS purchase_date,
    d.year,
    d.quarter,
    d.month,
    d.month_name,
    d.day_name,
    d.is_weekend,
    -- Customer & Geography
    c.customer_id,
    c.customer_unique_id,
    cg.zip_code_prefix AS customer_zip,
    cg.city AS customer_city,
    cg.state AS customer_state,
    -- Seller & Geography
    s.seller_id,
    sg.zip_code_prefix AS seller_zip,
    sg.city AS seller_city,
    sg.state AS seller_state,
    -- Cross-state logistics flag
    CASE
        WHEN cg.state = 'NA'
        OR sg.state = 'NA' THEN 'Unknown'
        WHEN cg.state = sg.state THEN 'Same State'
        ELSE 'Cross State'
    END AS shipping_scope,
    -- Product attributes
    p.product_id,
    p.category_name_en,
    p.category_name_pt,
    p.product_weight_g,
    -- Financial & Review measures
    f.price,
    f.freight_value,
    (f.price + f.freight_value) AS total_gmv,
    f.review_score
FROM warehouse.fact_order_items f
    JOIN warehouse.dim_date d ON f.purchase_date_key = d.date_key
    JOIN warehouse.dim_customers c ON f.customer_key = c.customer_key
    JOIN warehouse.dim_products p ON f.product_key = p.product_key
    JOIN warehouse.dim_sellers s ON f.seller_key = s.seller_key
    JOIN warehouse.dim_geolocation cg ON f.customer_geo_key = cg.geo_key
    JOIN warehouse.dim_geolocation sg ON f.seller_geo_key = sg.geo_key;
-- 2. Monthly KPIs & Month-over-Month (MoM) Growth
CREATE OR REPLACE VIEW analytics.vw_monthly_kpis AS WITH monthly_base AS (
        SELECT d.year,
            d.month,
            d.month_name,
            COUNT(DISTINCT f.order_id) AS total_orders,
            COUNT(*) AS total_items,
            ROUND(SUM(f.price), 2) AS product_revenue,
            ROUND(SUM(f.freight_value), 2) AS freight_revenue,
            ROUND(SUM(f.price + f.freight_value), 2) AS total_gmv,
            ROUND(
                SUM(f.price) / NULLIF(COUNT(DISTINCT f.order_id), 0),
                2
            ) AS avg_order_value,
            ROUND(AVG(f.review_score)::NUMERIC, 2) AS avg_review_score
        FROM warehouse.fact_order_items f
            JOIN warehouse.dim_date d ON f.purchase_date_key = d.date_key
        WHERE f.order_status NOT IN ('canceled', 'unavailable')
        GROUP BY d.year,
            d.month,
            d.month_name
    )
SELECT *,
    ROUND(
        (
            product_revenue - LAG(product_revenue) OVER (
                ORDER BY year,
                    month
            )
        ) / NULLIF(
            LAG(product_revenue) OVER (
                ORDER BY year,
                    month
            ),
            0
        ) * 100,
        2
    ) AS mom_revenue_growth_pct
FROM monthly_base
ORDER BY year,
    month;
-- 3. Product Category Performance & Revenue Share
CREATE OR REPLACE VIEW analytics.vw_category_performance AS
SELECT p.category_name_en,
    COUNT(DISTINCT f.order_id) AS total_orders,
    COUNT(*) AS total_units_sold,
    ROUND(SUM(f.price), 2) AS total_revenue,
    ROUND(
        SUM(f.price) / SUM(SUM(f.price)) OVER () * 100,
        2
    ) AS revenue_share_pct,
    ROUND(AVG(f.price), 2) AS avg_unit_price,
    ROUND(
        AVG(f.freight_value / NULLIF(f.price, 0)) * 100,
        2
    ) AS avg_freight_to_price_pct,
    ROUND(AVG(f.review_score)::NUMERIC, 2) AS avg_review_score
FROM warehouse.fact_order_items f
    JOIN warehouse.dim_products p ON f.product_key = p.product_key
WHERE f.order_status NOT IN ('canceled', 'unavailable')
GROUP BY p.category_name_en
ORDER BY total_revenue DESC;
-- 4. Seller Scorecard & Tier Segmentation
CREATE OR REPLACE VIEW analytics.vw_seller_performance AS WITH seller_stats AS (
        SELECT s.seller_id,
            sg.city AS seller_city,
            sg.state AS seller_state,
            COUNT(DISTINCT f.order_id) AS orders_fulfilled,
            COUNT(*) AS items_sold,
            COUNT(DISTINCT f.product_key) AS unique_products,
            ROUND(SUM(f.price), 2) AS total_revenue,
            ROUND(AVG(f.review_score)::NUMERIC, 2) AS avg_review_score
        FROM warehouse.fact_order_items f
            JOIN warehouse.dim_sellers s ON f.seller_key = s.seller_key
            JOIN warehouse.dim_geolocation sg ON f.seller_geo_key = sg.geo_key
        WHERE f.order_status NOT IN ('canceled', 'unavailable')
            AND s.seller_key <> -1
        GROUP BY s.seller_id,
            sg.city,
            sg.state
    )
SELECT *,
    CASE
        WHEN total_revenue >= 50000 THEN 'Tier 1: Enterprise (>=50k)'
        WHEN total_revenue >= 10000 THEN 'Tier 2: Growth (10k-50k)'
        ELSE 'Tier 3: Long-Tail (<10k)'
    END AS seller_tier
FROM seller_stats
ORDER BY total_revenue DESC;
-- 5. Customer Retention & Lifetime Value (CLV)
CREATE OR REPLACE VIEW analytics.vw_customer_retention AS
SELECT c.customer_unique_id,
    MAX(cg.state) AS customer_state,
    COUNT(DISTINCT f.order_id) AS total_orders,
    COUNT(*) AS total_items,
    ROUND(SUM(f.price), 2) AS lifetime_spend,
    MIN(d.full_date) AS first_order_date,
    MAX(d.full_date) AS last_order_date,
    (MAX(d.full_date) - MIN(d.full_date)) AS customer_tenure_days,
    CASE
        WHEN COUNT(DISTINCT f.order_id) > 1 THEN 'Repeat Customer'
        ELSE 'One-Time Customer'
    END AS customer_segment
FROM warehouse.fact_order_items f
    JOIN warehouse.dim_customers c ON f.customer_key = c.customer_key
    JOIN warehouse.dim_geolocation cg ON f.customer_geo_key = cg.geo_key
    JOIN warehouse.dim_date d ON f.purchase_date_key = d.date_key
WHERE f.order_status NOT IN ('canceled', 'unavailable')
    AND c.customer_key <> -1
GROUP BY c.customer_unique_id;
-- 6. Order-Level Logistics, Delivery SLA & Payments (Zero Fan-Out)
CREATE OR REPLACE VIEW analytics.vw_order_logistics_payments AS WITH payment_agg AS (
        SELECT order_id,
            ROUND(SUM(payment_value)::NUMERIC, 2) AS total_payment_value,
            MAX(payment_installments) AS max_installments,
            COUNT(*) AS payment_transactions
        FROM cleaned.order_payments
        GROUP BY order_id
    ),
    primary_payment AS (
        SELECT DISTINCT ON (order_id) order_id,
            payment_type AS primary_payment_type
        FROM cleaned.order_payments
        ORDER BY order_id,
            payment_value DESC,
            payment_sequential ASC
    )
SELECT o.order_id,
    o.customer_id,
    c.customer_unique_id,
    COALESCE(cg.state, 'NA') AS customer_state,
    COALESCE(cg.city, 'Unknown') AS customer_city,
    o.order_status,
    d.full_date AS purchase_date,
    d.year,
    d.month,
    d.month_name,
    -- Delivery SLA metrics (in days)
    CASE
        WHEN o.order_delivered_customer_date IS NOT NULL THEN ROUND(
            (
                EXTRACT(
                    EPOCH
                    FROM (
                            o.order_delivered_customer_date - o.order_purchase_timestamp
                        )
                ) / 86400.0
            )::NUMERIC,
            1
        )
    END AS actual_delivery_days,
    ROUND(
        (
            EXTRACT(
                EPOCH
                FROM (
                        o.order_estimated_delivery_date - o.order_purchase_timestamp
                    )
            ) / 86400.0
        )::NUMERIC,
        1
    ) AS estimated_delivery_days,
    CASE
        WHEN o.order_delivered_customer_date IS NOT NULL THEN ROUND(
            (
                EXTRACT(
                    EPOCH
                    FROM (
                            o.order_delivered_customer_date - o.order_estimated_delivery_date
                        )
                ) / 86400.0
            )::NUMERIC,
            1
        )
    END AS delay_vs_estimated_days,
    CASE
        WHEN o.order_status IN ('canceled', 'unavailable') THEN 'Canceled / Unavailable'
        WHEN o.order_delivered_customer_date IS NULL THEN 'In Transit / Pending'
        WHEN o.order_delivered_customer_date::DATE <= o.order_estimated_delivery_date::DATE THEN 'On Time'
        ELSE 'Delayed'
    END AS delivery_sla_status,
    -- Payment metrics
    COALESCE(pp.primary_payment_type, 'unknown') AS primary_payment_type,
    COALESCE(pa.total_payment_value, 0) AS total_payment_value,
    COALESCE(pa.max_installments, 1) AS max_installments,
    COALESCE(pa.payment_transactions, 0) AS payment_transactions
FROM cleaned.orders o
    JOIN warehouse.dim_date d ON d.full_date = o.order_purchase_timestamp::DATE
    LEFT JOIN warehouse.dim_customers c ON c.customer_id = o.customer_id
    LEFT JOIN cleaned.customers sc ON sc.customer_id = o.customer_id
    LEFT JOIN warehouse.dim_geolocation cg ON cg.zip_code_prefix = sc.customer_zip_code_prefix::VARCHAR
    LEFT JOIN payment_agg pa ON pa.order_id = o.order_id
    LEFT JOIN primary_payment pp ON pp.order_id = o.order_id;

COMMIT;
