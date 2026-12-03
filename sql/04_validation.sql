-- ============================================================
-- 04_validation.sql
-- Data Warehouse validation checks.
-- Read-only: this script does NOT insert, update, delete,
-- truncate, or alter any data or table.
-- Run after the warehouse has been populated.
-- ============================================================

-- 1. Row-count comparison: cleaned source vs warehouse dimensions
SELECT 'customers' AS entity,
       (SELECT COUNT(*) FROM cleaned.stg_customers) AS source_rows,
       (SELECT COUNT(*) FROM warehouse.dim_customers) AS warehouse_rows,
       (SELECT COUNT(*) FROM cleaned.stg_customers)
         - (SELECT COUNT(*) FROM warehouse.dim_customers) AS difference
UNION ALL
SELECT 'products',
       (SELECT COUNT(*) FROM cleaned.stg_products),
       (SELECT COUNT(*) FROM warehouse.dim_products),
       (SELECT COUNT(*) FROM cleaned.stg_products)
         - (SELECT COUNT(*) FROM warehouse.dim_products)
UNION ALL
SELECT 'sellers',
       (SELECT COUNT(*) FROM cleaned.stg_sellers),
       (SELECT COUNT(*) FROM warehouse.dim_sellers),
       (SELECT COUNT(*) FROM cleaned.stg_sellers)
         - (SELECT COUNT(*) FROM warehouse.dim_sellers)
UNION ALL
SELECT 'geolocation',
       (SELECT COUNT(*) FROM cleaned.stg_geolocation),
       (SELECT COUNT(*) FROM warehouse.dim_geolocation),
       (SELECT COUNT(*) FROM cleaned.stg_geolocation)
         - (SELECT COUNT(*) FROM warehouse.dim_geolocation)
UNION ALL
SELECT 'order_items',
       (SELECT COUNT(*) FROM cleaned.stg_order_items),
       (SELECT COUNT(*) FROM warehouse.fact_order_items),
       (SELECT COUNT(*) FROM cleaned.stg_order_items)
         - (SELECT COUNT(*) FROM warehouse.fact_order_items)
UNION ALL
SELECT 'dates',
       (SELECT COUNT(*)
        FROM generate_series(
            (SELECT MIN(order_purchase_timestamp)::DATE FROM cleaned.stg_orders),
            (SELECT MAX(order_purchase_timestamp)::DATE FROM cleaned.stg_orders),
            INTERVAL '1 day'
        ) AS expected_calendar_dates),
       (SELECT COUNT(*) FROM warehouse.dim_date),
       (SELECT COUNT(*)
        FROM generate_series(
            (SELECT MIN(order_purchase_timestamp)::DATE FROM cleaned.stg_orders),
            (SELECT MAX(order_purchase_timestamp)::DATE FROM cleaned.stg_orders),
            INTERVAL '1 day'
        ) AS expected_calendar_dates)
         - (SELECT COUNT(*) FROM warehouse.dim_date);

-- 2. Fact-table key completeness
SELECT
    COUNT(*) FILTER (WHERE customer_key IS NULL) AS missing_customer_keys,
    COUNT(*) FILTER (WHERE product_key IS NULL) AS missing_product_keys,
    COUNT(*) FILTER (WHERE seller_key IS NULL) AS missing_seller_keys,
    COUNT(*) FILTER (WHERE purchase_date_key IS NULL) AS missing_date_keys
FROM warehouse.fact_order_items;

-- 3. Duplicate natural keys in dimensions and duplicate fact grain
SELECT 'dim_customers.customer_id' AS check_name, COUNT(*) AS duplicate_groups
FROM (
    SELECT customer_id
    FROM warehouse.dim_customers
    GROUP BY customer_id
    HAVING COUNT(*) > 1
) d
UNION ALL
SELECT 'dim_products.product_id', COUNT(*)
FROM (
    SELECT product_id
    FROM warehouse.dim_products
    GROUP BY product_id
    HAVING COUNT(*) > 1
) d
UNION ALL
SELECT 'dim_sellers.seller_id', COUNT(*)
FROM (
    SELECT seller_id
    FROM warehouse.dim_sellers
    GROUP BY seller_id
    HAVING COUNT(*) > 1
) d
UNION ALL
SELECT 'dim_geolocation.zip_code_prefix', COUNT(*)
FROM (
    SELECT zip_code_prefix
    FROM warehouse.dim_geolocation
    GROUP BY zip_code_prefix
    HAVING COUNT(*) > 1
) d
UNION ALL
SELECT 'dim_date.full_date', COUNT(*)
FROM (
    SELECT full_date
    FROM warehouse.dim_date
    GROUP BY full_date
    HAVING COUNT(*) > 1
) d
UNION ALL
SELECT 'fact_order_items(order_id, order_item_id)', COUNT(*)
FROM (
    SELECT order_id, order_item_id
    FROM warehouse.fact_order_items
    GROUP BY order_id, order_item_id
    HAVING COUNT(*) > 1
) d;

-- 4. Referential integrity: fact rows without matching dimension rows
SELECT
    COUNT(*) FILTER (WHERE c.customer_key IS NULL) AS orphan_customer_rows,
    COUNT(*) FILTER (WHERE p.product_key IS NULL) AS orphan_product_rows,
    COUNT(*) FILTER (WHERE s.seller_key IS NULL) AS orphan_seller_rows,
    COUNT(*) FILTER (WHERE d.date_key IS NULL) AS orphan_date_rows
FROM warehouse.fact_order_items f
LEFT JOIN warehouse.dim_customers c ON f.customer_key = c.customer_key
LEFT JOIN warehouse.dim_products p ON f.product_key = p.product_key
LEFT JOIN warehouse.dim_sellers s ON f.seller_key = s.seller_key
LEFT JOIN warehouse.dim_date d ON f.purchase_date_key = d.date_key;

-- 5. Invalid numeric values and review-score range
SELECT
    COUNT(*) FILTER (WHERE price < 0) AS negative_price_rows,
    COUNT(*) FILTER (WHERE freight_value < 0) AS negative_freight_rows,
    COUNT(*) FILTER (
        WHERE review_score IS NOT NULL
          AND review_score NOT BETWEEN 1 AND 5
    ) AS invalid_review_score_rows,
    COUNT(*) FILTER (WHERE review_score IS NULL) AS rows_without_review
FROM warehouse.fact_order_items;

-- 6. Compare source and warehouse financial totals.
-- Payment value is intentionally excluded because it is order-level
-- and would be repeated if joined to the order-item fact table.
SELECT
    (SELECT ROUND(SUM(price), 2) FROM cleaned.stg_order_items)
        AS source_price_total,
    (SELECT ROUND(SUM(price), 2) FROM warehouse.fact_order_items)
        AS warehouse_price_total,
    (SELECT ROUND(SUM(freight_value), 2) FROM cleaned.stg_order_items)
        AS source_freight_total,
    (SELECT ROUND(SUM(freight_value), 2) FROM warehouse.fact_order_items)
        AS warehouse_freight_total;

-- 7. Review coverage summary (missing reviews are informational).
SELECT
    COUNT(*) AS total_fact_rows,
    COUNT(review_score) AS rows_with_reviews,
    COUNT(*) FILTER (WHERE review_score IS NULL) AS rows_without_reviews,
    MIN(review_score) AS minimum_review_score,
    MAX(review_score) AS maximum_review_score,
    ROUND(AVG(review_score)::NUMERIC, 2) AS average_review_score
FROM warehouse.fact_order_items;

-- 8. List actual order statuses found in the warehouse.
-- Informational check; does not assume a fixed list of statuses.
SELECT order_status, COUNT(*) AS fact_rows
FROM warehouse.fact_order_items
GROUP BY order_status
ORDER BY fact_rows DESC, order_status;
