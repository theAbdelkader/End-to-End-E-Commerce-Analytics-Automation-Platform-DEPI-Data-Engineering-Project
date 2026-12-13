-- Run in ecommerce_analytics after Hop finishes. Read-only.
WITH checks AS (
SELECT 'cleaned' AS stage,'customers count' AS test,abs(count(*)-99441) AS violations,'FAIL' AS severity FROM cleaned.customers
UNION ALL SELECT 'cleaned','orders count',abs(count(*)-99441),'FAIL' FROM cleaned.orders
UNION ALL SELECT 'cleaned','items count',abs(count(*)-112650),'FAIL' FROM cleaned.order_items
UNION ALL SELECT 'cleaned','products count',abs(count(*)-32951),'FAIL' FROM cleaned.products
UNION ALL SELECT 'cleaned','sellers count',abs(count(*)-3095),'FAIL' FROM cleaned.sellers
UNION ALL SELECT 'cleaned','payments count',abs(count(*)-103886),'FAIL' FROM cleaned.order_payments
UNION ALL SELECT 'cleaned','reviews count',abs(count(*)-99224),'FAIL' FROM cleaned.order_reviews
UNION ALL SELECT 'cleaned','geolocation zip count',abs(count(DISTINCT zip_code_prefix)-19015),'FAIL' FROM cleaned.geolocation
UNION ALL SELECT 'cleaned','duplicate geography',count(*)-count(DISTINCT zip_code_prefix),'FAIL' FROM cleaned.geolocation
UNION ALL SELECT 'cleaned','duplicate customer keys',count(*)-count(DISTINCT customer_id),'FAIL' FROM cleaned.customers
UNION ALL SELECT 'cleaned','duplicate order keys',count(*)-count(DISTINCT order_id),'FAIL' FROM cleaned.orders
UNION ALL SELECT 'cleaned','duplicate product keys',count(*)-count(DISTINCT product_id),'FAIL' FROM cleaned.products
UNION ALL SELECT 'cleaned','duplicate seller keys',count(*)-count(DISTINCT seller_id),'FAIL' FROM cleaned.sellers
UNION ALL SELECT 'cleaned','duplicate item grain',count(*)-count(DISTINCT (order_id,order_item_id)),'FAIL' FROM cleaned.order_items
UNION ALL SELECT 'cleaned','invalid item values',count(*),'FAIL' FROM cleaned.order_items WHERE price IS NULL OR freight_value IS NULL OR price<0 OR freight_value<0 OR order_id IS NULL OR order_item_id IS NULL OR order_item_id<1
UNION ALL SELECT 'cleaned','invalid review scores',count(*),'FAIL' FROM cleaned.order_reviews WHERE review_score IS NULL OR review_score NOT BETWEEN 1 AND 5
UNION ALL SELECT 'cleaned','invalid geography',count(*),'FAIL' FROM cleaned.geolocation WHERE latitude IS NULL OR longitude IS NULL OR latitude NOT BETWEEN -90 AND 90 OR longitude NOT BETWEEN -180 AND 180
UNION ALL SELECT 'cleaned','invalid purchase dates',count(*),'WARN' FROM cleaned.orders WHERE order_purchase_timestamp IS NULL OR order_approved_at<order_purchase_timestamp OR order_delivered_customer_date<order_purchase_timestamp
UNION ALL SELECT 'cleaned','missing purchase dates',count(*),'FAIL' FROM cleaned.orders WHERE order_purchase_timestamp IS NULL
UNION ALL SELECT 'cleaned','missing item references',count(*),'FAIL' FROM cleaned.order_items i LEFT JOIN cleaned.orders o USING(order_id) LEFT JOIN cleaned.products p USING(product_id) LEFT JOIN cleaned.sellers s USING(seller_id) WHERE o.order_id IS NULL OR p.product_id IS NULL OR s.seller_id IS NULL
UNION ALL SELECT 'warehouse','fact count',abs(count(*)-112650),'FAIL' FROM warehouse.fact_order_items
UNION ALL SELECT 'warehouse','duplicate global grain',count(*)-count(DISTINCT (order_id,order_item_id)),'FAIL' FROM warehouse.fact_order_items
UNION ALL SELECT 'warehouse','customer dimension count',abs(count(*)-99442),'FAIL' FROM warehouse.dim_customers
UNION ALL SELECT 'warehouse','product dimension count',abs(count(*)-32952),'FAIL' FROM warehouse.dim_products
UNION ALL SELECT 'warehouse','seller dimension count',abs(count(*)-3096),'FAIL' FROM warehouse.dim_sellers
UNION ALL SELECT 'warehouse','geo dimension count',abs(count(*)-19016),'FAIL' FROM warehouse.dim_geolocation
UNION ALL SELECT 'warehouse','date dimension count',abs(count(*)-1096),'FAIL' FROM warehouse.dim_date
UNION ALL SELECT 'warehouse','price baseline',CASE WHEN sum(price)=13591643.70 THEN 0 ELSE 1 END,'FAIL' FROM warehouse.fact_order_items
UNION ALL SELECT 'warehouse','freight baseline',CASE WHEN sum(freight_value)=2251909.54 THEN 0 ELSE 1 END,'FAIL' FROM warehouse.fact_order_items
UNION ALL SELECT 'warehouse','unknown core dimensions',count(*),'FAIL' FROM warehouse.fact_order_items WHERE customer_key=-1 OR product_key=-1 OR seller_key=-1
UNION ALL SELECT 'warehouse','unknown customer geography',count(*),'WARN' FROM warehouse.fact_order_items WHERE customer_geo_key=-1
UNION ALL SELECT 'warehouse','unknown seller geography',count(*),'WARN' FROM warehouse.fact_order_items WHERE seller_geo_key=-1
UNION ALL SELECT 'warehouse','missing reviews',count(*),'WARN' FROM warehouse.fact_order_items WHERE review_score IS NULL
UNION ALL SELECT 'warehouse','default partition',count(*),'FAIL' FROM warehouse.fact_order_items_default
UNION ALL SELECT 'warehouse','row-level financial mismatch',count(*),'FAIL' FROM cleaned.order_items i FULL JOIN warehouse.fact_order_items f USING(order_id,order_item_id) WHERE i.order_id IS NULL OR f.order_id IS NULL OR i.price IS DISTINCT FROM f.price OR i.freight_value IS DISTINCT FROM f.freight_value
UNION ALL SELECT 'warehouse','dimension mapping mismatch',count(*),'FAIL' FROM warehouse.fact_order_items f LEFT JOIN cleaned.order_items i USING(order_id,order_item_id) LEFT JOIN cleaned.orders o ON o.order_id=f.order_id LEFT JOIN warehouse.dim_customers c ON c.customer_key=f.customer_key LEFT JOIN warehouse.dim_products p ON p.product_key=f.product_key LEFT JOIN warehouse.dim_sellers s ON s.seller_key=f.seller_key LEFT JOIN warehouse.dim_date d ON d.date_key=f.purchase_date_key WHERE c.customer_id IS DISTINCT FROM o.customer_id OR p.product_id IS DISTINCT FROM i.product_id OR s.seller_id IS DISTINCT FROM i.seller_id OR d.full_date IS DISTINCT FROM o.order_purchase_timestamp::date OR f.order_status IS DISTINCT FROM o.order_status
UNION ALL SELECT 'warehouse','orphan dimension keys',count(*),'FAIL' FROM warehouse.fact_order_items f LEFT JOIN warehouse.dim_customers c USING(customer_key) LEFT JOIN warehouse.dim_products p USING(product_key) LEFT JOIN warehouse.dim_sellers s USING(seller_key) LEFT JOIN warehouse.dim_date d ON d.date_key=f.purchase_date_key LEFT JOIN warehouse.dim_geolocation cg ON cg.geo_key=f.customer_geo_key LEFT JOIN warehouse.dim_geolocation sg ON sg.geo_key=f.seller_geo_key WHERE c.customer_key IS NULL OR p.product_key IS NULL OR s.seller_key IS NULL OR d.date_key IS NULL OR cg.geo_key IS NULL OR sg.geo_key IS NULL
UNION ALL SELECT 'warehouse','review mapping mismatch',count(*),'FAIL' FROM warehouse.fact_order_items f LEFT JOIN (SELECT DISTINCT ON(order_id) order_id,review_score FROM cleaned.order_reviews ORDER BY order_id,review_answer_timestamp DESC NULLS LAST,review_id,review_score) r USING(order_id) WHERE f.review_score IS DISTINCT FROM r.review_score
UNION ALL SELECT 'analytics','sales view count',abs(count(*)-112650),'FAIL' FROM analytics.vw_sales_obt
UNION ALL SELECT 'analytics','sales view GMV',CASE WHEN sum(total_gmv)=15843553.24 THEN 0 ELSE 1 END,'FAIL' FROM analytics.vw_sales_obt
)
SELECT stage,test,violations,CASE WHEN violations=0 THEN 'PASS' ELSE severity END AS result FROM checks ORDER BY stage,test;
