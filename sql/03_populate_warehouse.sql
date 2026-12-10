-- ============================================================
-- 03_populate_warehouse.sql  (v2: idempotent + recoverable)
-- Full reload of the star schema from the cleaned layer.
--
-- Recovery design:
--   * The whole load runs in ONE transaction (all-or-nothing).
--     TRUNCATE is transactional in PostgreSQL, so on any error
--     everything rolls back and the warehouse keeps the previous good data.
--   * TRUNCATE ... RESTART IDENTITY at the start makes the script idempotent:
--     running it 1 time or 10 times gives the same result (no duplicates).
--   * An advisory lock stops two loads from running at the same time.
--   * A quality gate (step 9) checks the result BEFORE COMMIT; if a check
--     fails it raises an error and the load is rolled back.
--   * etl_run_log records RUNNING / SUCCESS (FAILED is set by the runner script).
--
-- Run with:  psql -v ON_ERROR_STOP=1 -f 03_populate_warehouse.sql
-- ============================================================

-- 0. Log the start of the run (autocommit, so it survives a rollback)
INSERT INTO warehouse.etl_run_log (job_name) VALUES ('warehouse_load');

BEGIN;

-- 1. Only one warehouse load at a time (lock is released at COMMIT/ROLLBACK)
SELECT pg_advisory_xact_lock(20260001);

-- 2. Empty the star schema (fact and dimensions together) and reset surrogate keys
TRUNCATE warehouse.fact_order_items,
         warehouse.dim_customers, warehouse.dim_products, warehouse.dim_sellers,
         warehouse.dim_geolocation, warehouse.dim_date
RESTART IDENTITY;

-- 3. "Unknown" members (key = -1) so fact foreign keys can be NOT NULL
INSERT INTO warehouse.dim_geolocation (geo_key, zip_code_prefix, city, state)
VALUES (-1, 'UNKNOWN', 'Unknown', 'NA');
INSERT INTO warehouse.dim_customers (customer_key, customer_id, customer_unique_id)
VALUES (-1, 'UNKNOWN', 'UNKNOWN');
INSERT INTO warehouse.dim_products (product_key, product_id, category_name_en, category_name_pt)
VALUES (-1, 'UNKNOWN', 'Unknown', 'Unknown');
INSERT INTO warehouse.dim_sellers (seller_key, seller_id)
VALUES (-1, 'UNKNOWN');

-- 4. dim_geolocation (one row per zip code prefix)
INSERT INTO warehouse.dim_geolocation (zip_code_prefix, city, state)
SELECT DISTINCT ON (zip_code_prefix::VARCHAR)
       zip_code_prefix::VARCHAR, INITCAP(city), UPPER(state)
FROM cleaned.stg_geolocation
ORDER BY zip_code_prefix::VARCHAR;

-- 5. dim_customers, dim_products, dim_sellers
INSERT INTO warehouse.dim_customers (customer_id, customer_unique_id)
SELECT DISTINCT customer_id, customer_unique_id
FROM cleaned.stg_customers;

INSERT INTO warehouse.dim_products (product_id, category_name_en, category_name_pt,
        product_weight_g, product_length_cm, product_height_cm, product_width_cm)
SELECT DISTINCT product_id,
       COALESCE(product_category_name_en, 'N/A'),
       COALESCE(product_category_name_pt, 'N/A'),
       product_weight_g, product_length_cm, product_height_cm, product_width_cm
FROM cleaned.stg_products;

INSERT INTO warehouse.dim_sellers (seller_id)
SELECT DISTINCT seller_id
FROM cleaned.stg_sellers;

-- 6. dim_date: a continuous calendar covering full years (needed for time intelligence)
INSERT INTO warehouse.dim_date (date_key, full_date, year, quarter, month, month_name,
                                day, day_of_week, day_name, is_weekend)
SELECT TO_CHAR(d, 'YYYYMMDD')::INT,
       d::DATE,
       EXTRACT(YEAR    FROM d)::INT,
       EXTRACT(QUARTER FROM d)::INT,
       EXTRACT(MONTH   FROM d)::INT,
       TO_CHAR(d, 'FMMonth'),            -- FM = no trailing spaces
       EXTRACT(DAY     FROM d)::INT,
       EXTRACT(ISODOW  FROM d)::INT,     -- 1 = Monday ... 7 = Sunday
       TO_CHAR(d, 'FMDay'),
       EXTRACT(ISODOW  FROM d) IN (6, 7)
FROM generate_series(
        (SELECT DATE_TRUNC('year', MIN(order_purchase_timestamp)) FROM cleaned.stg_orders),
        (SELECT DATE_TRUNC('year', MAX(order_purchase_timestamp)) + INTERVAL '1 year - 1 day'
           FROM cleaned.stg_orders),
        INTERVAL '1 day') AS g(d);

-- 7. One review per order (latest answer) to avoid fan-out in the fact join
CREATE TEMP TABLE tmp_order_review ON COMMIT DROP AS
SELECT DISTINCT ON (order_id) order_id, review_score
FROM cleaned.stg_order_reviews
ORDER BY order_id, review_answer_timestamp DESC NULLS LAST;

-- 8. Fact load: surrogate key lookups; missing members map to -1 (Unknown)
INSERT INTO warehouse.fact_order_items (
        customer_key, product_key, seller_key, purchase_date_key,
        customer_geo_key, seller_geo_key,
        order_id, order_item_id, order_status, price, freight_value, review_score)
SELECT COALESCE(c.customer_key, -1),
       COALESCE(p.product_key, -1),
       COALESCE(s.seller_key, -1),
       d.date_key,
       COALESCE(geo_cust.geo_key, -1),
       COALESCE(geo_sell.geo_key, -1),
       i.order_id, i.order_item_id, o.order_status,
       i.price, i.freight_value, r.review_score
FROM cleaned.stg_order_items i
JOIN cleaned.stg_orders o            ON o.order_id = i.order_id
JOIN warehouse.dim_date d            ON d.full_date = o.order_purchase_timestamp::DATE
LEFT JOIN warehouse.dim_customers c  ON c.customer_id = o.customer_id
LEFT JOIN warehouse.dim_products p   ON p.product_id  = i.product_id
LEFT JOIN warehouse.dim_sellers s    ON s.seller_id   = i.seller_id
LEFT JOIN cleaned.stg_customers raw_c ON raw_c.customer_id = o.customer_id
LEFT JOIN warehouse.dim_geolocation geo_cust
       ON geo_cust.zip_code_prefix = raw_c.customer_zip_code_prefix::VARCHAR
LEFT JOIN cleaned.stg_sellers raw_s  ON raw_s.seller_id = i.seller_id
LEFT JOIN warehouse.dim_geolocation geo_sell
       ON geo_sell.zip_code_prefix = raw_s.seller_zip_code_prefix::VARCHAR
LEFT JOIN tmp_order_review r         ON r.order_id = i.order_id;

-- 9. Quality gate: reconcile with the source BEFORE committing
DO $$
DECLARE
    src_rows BIGINT; wh_rows BIGINT;
    src_rev  NUMERIC; wh_rev NUMERIC;
BEGIN
    SELECT COUNT(*), COALESCE(SUM(i.price), 0) INTO src_rows, src_rev
    FROM cleaned.stg_order_items i JOIN cleaned.stg_orders o ON o.order_id = i.order_id;

    SELECT COUNT(*), COALESCE(SUM(price), 0) INTO wh_rows, wh_rev
    FROM warehouse.fact_order_items;

    IF wh_rows = 0 THEN
        RAISE EXCEPTION 'Quality gate failed: fact table is empty';
    END IF;
    IF wh_rows <> src_rows THEN
        RAISE EXCEPTION 'Quality gate failed: fact rows % <> source rows %', wh_rows, src_rows;
    END IF;
    IF wh_rev <> src_rev THEN
        RAISE EXCEPTION 'Quality gate failed: revenue % <> source revenue %', wh_rev, src_rev;
    END IF;
END $$;

-- 10. Mark this run as successful (committed together with the data)
UPDATE warehouse.etl_run_log
SET status = 'SUCCESS', finished_at = now(),
    fact_rows = (SELECT COUNT(*) FROM warehouse.fact_order_items),
    revenue   = (SELECT SUM(price) FROM warehouse.fact_order_items)
WHERE run_id = (SELECT MAX(run_id) FROM warehouse.etl_run_log
                WHERE job_name = 'warehouse_load' AND status = 'RUNNING');

COMMIT;
