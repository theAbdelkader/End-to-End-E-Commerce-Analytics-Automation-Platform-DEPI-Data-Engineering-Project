CREATE SCHEMA IF NOT EXISTS cleaned_build;

CREATE TABLE IF NOT EXISTS cleaned_build.customers (
  customer_id TEXT, customer_unique_id TEXT, customer_zip_code_prefix INT,
  customer_city TEXT, customer_state TEXT);

CREATE TABLE IF NOT EXISTS cleaned_build.geolocation (
  zip_code_prefix INT, latitude NUMERIC, longitude NUMERIC, city TEXT, state TEXT);

CREATE TABLE IF NOT EXISTS cleaned_build.products (
  product_id TEXT, product_category_name_pt TEXT, product_category_name_en TEXT,
  product_name_length INT, product_description_length INT, product_photos_qty INT,
  product_weight_g NUMERIC, product_length_cm NUMERIC,
  product_height_cm NUMERIC, product_width_cm NUMERIC);

CREATE TABLE IF NOT EXISTS cleaned_build.sellers (
  seller_id TEXT, seller_zip_code_prefix INT, seller_city TEXT, seller_state TEXT);

CREATE TABLE IF NOT EXISTS cleaned_build.orders (
  order_id TEXT, customer_id TEXT, order_status TEXT,
  order_purchase_timestamp TIMESTAMP, order_approved_at TIMESTAMP,
  order_delivered_carrier_date TIMESTAMP, order_delivered_customer_date TIMESTAMP,
  order_estimated_delivery_date TIMESTAMP);

CREATE TABLE IF NOT EXISTS cleaned_build.order_items (
  order_id TEXT, order_item_id INT, product_id TEXT, seller_id TEXT,
  shipping_limit_date TIMESTAMP, price NUMERIC(10,2), freight_value NUMERIC(10,2));

CREATE TABLE IF NOT EXISTS cleaned_build.order_payments (
  order_id TEXT, payment_sequential INT, payment_type TEXT,
  payment_installments INT, payment_value NUMERIC(10,2));

CREATE TABLE IF NOT EXISTS cleaned_build.order_reviews (
  review_id TEXT, order_id TEXT, review_score INT,
  review_comment_title TEXT, review_comment_message TEXT,
  review_creation_date TIMESTAMP, review_answer_timestamp TIMESTAMP);