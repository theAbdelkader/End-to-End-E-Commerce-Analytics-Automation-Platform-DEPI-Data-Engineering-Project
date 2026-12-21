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
CREATE INDEX IF NOT EXISTS idx_fact_customer_key    ON warehouse_build.fact_order_items (customer_key);
CREATE INDEX IF NOT EXISTS idx_fact_product_key     ON warehouse_build.fact_order_items (product_key);
CREATE INDEX IF NOT EXISTS idx_fact_seller_key      ON warehouse_build.fact_order_items (seller_key);
CREATE INDEX IF NOT EXISTS idx_fact_customer_geo_key ON warehouse_build.fact_order_items (customer_geo_key);
CREATE INDEX IF NOT EXISTS idx_fact_seller_geo_key  ON warehouse_build.fact_order_items (seller_geo_key);

-- 2. Slicer column on a dimension
CREATE INDEX IF NOT EXISTS idx_dim_products_category ON warehouse_build.dim_products (category_name_en);
CREATE INDEX IF NOT EXISTS idx_dim_geo_state         ON warehouse_build.dim_geolocation (state);

-- 3. Refresh planner statistics after the bulk load
ANALYZE warehouse_build.dim_customers;
ANALYZE warehouse_build.dim_products;
ANALYZE warehouse_build.dim_sellers;
ANALYZE warehouse_build.dim_geolocation;
ANALYZE warehouse_build.dim_date;
ANALYZE warehouse_build.fact_order_items;