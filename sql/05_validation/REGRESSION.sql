-- Run after two complete successful releases on the same dataset.
BEGIN READ ONLY;
WITH a AS (SELECT to_jsonb(f)-'fact_id' AS item FROM warehouse.fact_order_items f),
b AS (SELECT to_jsonb(f)-'fact_id' AS item FROM warehouse_previous.fact_order_items f)
SELECT count(*) AS changed_rows_expected_zero FROM ((TABLE a EXCEPT ALL TABLE b) UNION ALL (TABLE b EXCEPT ALL TABLE a)) delta;
SELECT * FROM analytics.vw_monthly_kpis WHERE year=2018 AND month=1;
SELECT status,count(*) FROM etl_control.run_log GROUP BY status;
EXPLAIN (ANALYZE,BUFFERS) SELECT product_key,sum(price) FROM warehouse.fact_order_items
WHERE purchase_date_key>=20170101 AND purchase_date_key<20180101 GROUP BY product_key;
ROLLBACK;
