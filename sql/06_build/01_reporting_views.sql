-- ============================================================
-- 06_create_analytics_views.sql
-- Semantic & Reporting Layer (schema: analytics) for Power BI.
-- Run AFTER 02_create_warehouse_tables.sql and Apache Hop warehouse pipelines
-- Keep the sales view at one row per order item.
-- ============================================================
CREATE SCHEMA IF NOT EXISTS analytics_build;
-- 1. Master Denormalized Sales View (Item Grain - One Big Table)
CREATE OR REPLACE VIEW analytics_build.vw_sales_obt AS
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
FROM warehouse_build.fact_order_items f
    JOIN warehouse_build.dim_date d ON f.purchase_date_key = d.date_key
    JOIN warehouse_build.dim_customers c ON f.customer_key = c.customer_key
    JOIN warehouse_build.dim_products p ON f.product_key = p.product_key
    JOIN warehouse_build.dim_sellers s ON f.seller_key = s.seller_key
    JOIN warehouse_build.dim_geolocation cg ON f.customer_geo_key = cg.geo_key
    JOIN warehouse_build.dim_geolocation sg ON f.seller_geo_key = sg.geo_key;
-- 2. Monthly KPIs & Month-over-Month (MoM) Growth
CREATE OR REPLACE VIEW analytics_build.vw_monthly_kpis AS WITH order_base AS (
        SELECT d.year, d.month, d.month_name, f.order_id,
               COUNT(*) AS units, SUM(f.price) AS products,
               SUM(f.freight_value) AS freight,
               MAX(f.review_score) AS score
        FROM warehouse_build.fact_order_items f
        JOIN warehouse_build.dim_date d ON d.date_key = f.purchase_date_key
        WHERE f.order_status NOT IN ('canceled', 'unavailable')
        GROUP BY d.year, d.month, d.month_name, f.order_id
    ), monthly_base AS (
        SELECT year, month, month_name,
               COUNT(*) AS total_orders,
               SUM(units)::bigint AS total_items,
               ROUND(SUM(products), 2) AS product_revenue,
               ROUND(SUM(freight), 2) AS freight_revenue,
               ROUND(SUM(products + freight), 2) AS total_gmv,
               ROUND(SUM(products) / NULLIF(COUNT(*), 0), 2) AS avg_order_value,
               ROUND(AVG(score)::numeric, 2) AS avg_review_score
        FROM order_base
        GROUP BY year, month, month_name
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
CREATE OR REPLACE VIEW analytics_build.vw_category_performance AS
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
FROM warehouse_build.fact_order_items f
    JOIN warehouse_build.dim_products p ON f.product_key = p.product_key
WHERE f.order_status NOT IN ('canceled', 'unavailable')
GROUP BY p.category_name_en
ORDER BY total_revenue DESC;
-- 4. Seller Scorecard & Tier Segmentation
CREATE OR REPLACE VIEW analytics_build.vw_seller_performance AS WITH seller_stats AS (
        SELECT s.seller_id,
            sg.city AS seller_city,
            sg.state AS seller_state,
            COUNT(DISTINCT f.order_id) AS orders_fulfilled,
            COUNT(*) AS items_sold,
            COUNT(DISTINCT f.product_key) AS unique_products,
            ROUND(SUM(f.price), 2) AS total_revenue,
            ROUND(AVG(f.review_score)::NUMERIC, 2) AS avg_review_score
        FROM warehouse_build.fact_order_items f
            JOIN warehouse_build.dim_sellers s ON f.seller_key = s.seller_key
            JOIN warehouse_build.dim_geolocation sg ON f.seller_geo_key = sg.geo_key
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
CREATE OR REPLACE VIEW analytics_build.vw_customer_retention AS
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
FROM warehouse_build.fact_order_items f
    JOIN warehouse_build.dim_customers c ON f.customer_key = c.customer_key
    JOIN warehouse_build.dim_geolocation cg ON f.customer_geo_key = cg.geo_key
    JOIN warehouse_build.dim_date d ON f.purchase_date_key = d.date_key
WHERE f.order_status NOT IN ('canceled', 'unavailable')
    AND c.customer_key <> -1
GROUP BY c.customer_unique_id;
-- 6. Order-Level Logistics, Delivery SLA & Payments (Zero Fan-Out)
CREATE OR REPLACE VIEW analytics_build.vw_order_logistics_payments AS WITH payment_agg AS (
        SELECT order_id,
            ROUND(SUM(payment_value)::NUMERIC, 2) AS total_payment_value,
            MAX(payment_installments) AS max_installments,
            COUNT(*) AS payment_transactions
        FROM cleaned_build.order_payments
        GROUP BY order_id
    ),
    primary_payment AS (
        SELECT DISTINCT ON (order_id) order_id,
            payment_type AS primary_payment_type
        FROM cleaned_build.order_payments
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
FROM cleaned_build.orders o
    JOIN warehouse_build.dim_date d ON d.full_date = o.order_purchase_timestamp::DATE
    LEFT JOIN warehouse_build.dim_customers c ON c.customer_id = o.customer_id
    LEFT JOIN cleaned_build.customers sc ON sc.customer_id = o.customer_id
    LEFT JOIN warehouse_build.dim_geolocation cg ON cg.zip_code_prefix = sc.customer_zip_code_prefix::VARCHAR
    LEFT JOIN payment_agg pa ON pa.order_id = o.order_id
    LEFT JOIN primary_payment pp ON pp.order_id = o.order_id;