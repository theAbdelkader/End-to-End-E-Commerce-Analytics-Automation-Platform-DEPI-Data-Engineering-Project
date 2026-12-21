DO $run$
DECLARE rid bigint; 
BEGIN
  IF current_database() <> 'ecommerce_analytics' THEN RAISE EXCEPTION 'Wrong project database'; END IF;
  SELECT run_id INTO STRICT rid FROM etl_control.run_log WHERE status='RUNNING' FOR UPDATE;
  IF to_regnamespace('analytics_build') IS NOT NULL THEN
    DROP VIEW IF EXISTS analytics_build.vw_sales_obt, analytics_build.vw_monthly_kpis, analytics_build.vw_category_performance, analytics_build.vw_seller_performance, analytics_build.vw_customer_retention, analytics_build.vw_order_logistics_payments RESTRICT;
    DROP SCHEMA analytics_build RESTRICT;
  END IF;
  IF to_regnamespace('warehouse_build') IS NOT NULL THEN
    DROP TABLE IF EXISTS warehouse_build.fact_order_items, warehouse_build.dim_date, warehouse_build.dim_customers, warehouse_build.dim_products, warehouse_build.dim_sellers, warehouse_build.dim_geolocation RESTRICT;
    DROP SCHEMA warehouse_build RESTRICT;
  END IF;
  IF to_regnamespace('cleaned_build') IS NOT NULL THEN
    DROP TABLE IF EXISTS cleaned_build.customers, cleaned_build.geolocation, cleaned_build.products, cleaned_build.sellers, cleaned_build.orders, cleaned_build.order_items, cleaned_build.order_payments, cleaned_build.order_reviews RESTRICT;
    DROP SCHEMA cleaned_build RESTRICT;
  END IF;
END $run$;
