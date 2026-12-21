DO $run$
DECLARE rid bigint; 
BEGIN
  IF current_database() <> 'ecommerce_analytics' THEN RAISE EXCEPTION 'Wrong project database'; END IF;
  SELECT run_id INTO STRICT rid FROM etl_control.run_log WHERE status='RUNNING' FOR UPDATE;
  PERFORM set_config('lock_timeout','15s',true);
  IF (SELECT count(*) FROM warehouse_build.fact_order_items) <> 112650 OR
     (SELECT sum(total_gmv) FROM analytics_build.vw_sales_obt) IS DISTINCT FROM 15843553.24 THEN
    RAISE EXCEPTION 'Incomplete release';
  END IF;
  IF to_regnamespace('analytics_previous') IS NOT NULL THEN
    DROP VIEW IF EXISTS analytics_previous.vw_sales_obt, analytics_previous.vw_monthly_kpis, analytics_previous.vw_category_performance, analytics_previous.vw_seller_performance, analytics_previous.vw_customer_retention, analytics_previous.vw_order_logistics_payments RESTRICT;
    DROP SCHEMA analytics_previous RESTRICT;
  END IF;
  IF to_regnamespace('warehouse_previous') IS NOT NULL THEN
    DROP TABLE IF EXISTS warehouse_previous.fact_order_items, warehouse_previous.dim_date, warehouse_previous.dim_customers, warehouse_previous.dim_products, warehouse_previous.dim_sellers, warehouse_previous.dim_geolocation RESTRICT;
    DROP SCHEMA warehouse_previous RESTRICT;
  END IF;
  IF to_regnamespace('cleaned_previous') IS NOT NULL THEN
    DROP TABLE IF EXISTS cleaned_previous.customers, cleaned_previous.geolocation, cleaned_previous.products, cleaned_previous.sellers, cleaned_previous.orders, cleaned_previous.order_items, cleaned_previous.order_payments, cleaned_previous.order_reviews RESTRICT;
    DROP SCHEMA cleaned_previous RESTRICT;
  END IF;
  IF to_regnamespace('cleaned') IS NOT NULL THEN ALTER SCHEMA cleaned RENAME TO cleaned_previous; END IF;
  ALTER SCHEMA cleaned_build RENAME TO cleaned;
  IF to_regnamespace('warehouse') IS NOT NULL THEN ALTER SCHEMA warehouse RENAME TO warehouse_previous; END IF;
  ALTER SCHEMA warehouse_build RENAME TO warehouse;
  IF to_regnamespace('analytics') IS NOT NULL THEN ALTER SCHEMA analytics RENAME TO analytics_previous; END IF;
  ALTER SCHEMA analytics_build RENAME TO analytics;
  UPDATE etl_control.run_log SET status='SUCCESS',finished_at=clock_timestamp() WHERE run_id=rid;
END $run$;
