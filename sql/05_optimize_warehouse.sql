-- ============================================================
-- DATA WAREHOUSE PERFORMANCE OPTIMIZATION & INDEXING
-- Purpose: Speed up Power BI Star Schema JOINs & Slicer Filtering
-- ============================================================
-- 1. Foreign Key Indexes on Fact Table (Accelerates Star Schema JOINs)
CREATE INDEX IF NOT EXISTS idx_fact_customer_key ON warehouse.fact_order_items (customer_key);
CREATE INDEX IF NOT EXISTS idx_fact_product_key ON warehouse.fact_order_items (product_key);
CREATE INDEX IF NOT EXISTS idx_fact_seller_key ON warehouse.fact_order_items (seller_key);
CREATE INDEX IF NOT EXISTS idx_fact_purchase_date_key ON warehouse.fact_order_items (purchase_date_key);
-- 2. Role-Playing Geolocation Foreign Key Indexes
CREATE INDEX IF NOT EXISTS idx_fact_customer_geo_key ON warehouse.fact_order_items (customer_geo_key);
CREATE INDEX IF NOT EXISTS idx_fact_seller_geo_key ON warehouse.fact_order_items (seller_geo_key);
-- 3. Indexes on Order Degenerate Dimensions
CREATE INDEX IF NOT EXISTS idx_fact_order_id ON warehouse.fact_order_items (order_id);
CREATE INDEX IF NOT EXISTS idx_fact_order_status ON warehouse.fact_order_items (order_status);
-- 4. Dimension Slicer Indexes (Accelerates Power BI Dashboard Filters)
CREATE INDEX IF NOT EXISTS idx_dim_products_category ON warehouse.dim_products (category_name_en);
CREATE INDEX IF NOT EXISTS idx_dim_geo_zip ON warehouse.dim_geolocation (zip_code_prefix);
CREATE INDEX IF NOT EXISTS idx_dim_date_full_date ON warehouse.dim_date (full_date);
-- 5. Update PostgreSQL Optimizer Statistics
ANALYZE warehouse.dim_customers;
ANALYZE warehouse.dim_products;
ANALYZE warehouse.dim_sellers;
ANALYZE warehouse.dim_geolocation;
ANALYZE warehouse.dim_date;
ANALYZE warehouse.fact_order_items;