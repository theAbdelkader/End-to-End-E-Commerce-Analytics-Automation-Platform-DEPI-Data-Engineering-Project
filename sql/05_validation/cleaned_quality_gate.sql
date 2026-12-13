DO $$
DECLARE failure_text text;
BEGIN
 WITH checks(stage,test,violations,severity) AS (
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
 ) SELECT string_agg(test || ': ' || violations, '; ' ORDER BY test) INTO failure_text FROM checks WHERE severity='FAIL' AND violations<>0;
 IF failure_text IS NOT NULL THEN RAISE EXCEPTION 'cleaned quality gate: %', failure_text; END IF;
END $$;
