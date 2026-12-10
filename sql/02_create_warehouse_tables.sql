-- ============================================================
-- 02_create_warehouse_tables.sql  (v2: physical design)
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
    geo_key          SERIAL       PRIMARY KEY,
    zip_code_prefix  VARCHAR(10)  NOT NULL UNIQUE,
    city             VARCHAR(100),
    state            VARCHAR(10)
);

-- 2. Customers dimension
CREATE TABLE warehouse.dim_customers (
    customer_key        SERIAL      PRIMARY KEY,
    customer_id         VARCHAR(50) NOT NULL UNIQUE,
    customer_unique_id  VARCHAR(50) NOT NULL
);

-- 3. Products dimension
CREATE TABLE warehouse.dim_products (
    product_key        SERIAL       PRIMARY KEY,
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
    seller_key  SERIAL      PRIMARY KEY,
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

-- 7. ETL run log (kept across reloads: it is NOT dropped above)
CREATE TABLE IF NOT EXISTS warehouse.etl_run_log (
    run_id       BIGSERIAL   PRIMARY KEY,
    job_name     VARCHAR(100) NOT NULL,
    started_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    finished_at  TIMESTAMPTZ,
    status       VARCHAR(20) NOT NULL DEFAULT 'RUNNING'
                 CHECK (status IN ('RUNNING', 'SUCCESS', 'FAILED')),
    fact_rows    BIGINT,
    revenue      NUMERIC(14,2),
    message      TEXT
);
