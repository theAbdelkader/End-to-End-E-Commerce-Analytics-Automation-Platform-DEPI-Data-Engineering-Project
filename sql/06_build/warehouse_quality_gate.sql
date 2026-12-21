DO $$
DECLARE failure_text text;
BEGIN
 WITH checks(stage,test,violations,severity) AS (
SELECT 'warehouse','fact count',abs(count(*)-112650),'FAIL' FROM warehouse_build.fact_order_items
UNION ALL SELECT 'warehouse','duplicate global grain',count(*)-count(DISTINCT (order_id,order_item_id)),'FAIL' FROM warehouse_build.fact_order_items
UNION ALL SELECT 'warehouse','customer dimension count',abs(count(*)-99442),'FAIL' FROM warehouse_build.dim_customers
UNION ALL SELECT 'warehouse','product dimension count',abs(count(*)-32952),'FAIL' FROM warehouse_build.dim_products
UNION ALL SELECT 'warehouse','seller dimension count',abs(count(*)-3096),'FAIL' FROM warehouse_build.dim_sellers
UNION ALL SELECT 'warehouse','geo dimension count',abs(count(*)-19016),'FAIL' FROM warehouse_build.dim_geolocation
UNION ALL SELECT 'warehouse','date dimension count',abs(count(*)-1096),'FAIL' FROM warehouse_build.dim_date
UNION ALL SELECT 'warehouse','price baseline',CASE WHEN sum(price)=13591643.70 THEN 0 ELSE 1 END,'FAIL' FROM warehouse_build.fact_order_items
UNION ALL SELECT 'warehouse','freight baseline',CASE WHEN sum(freight_value)=2251909.54 THEN 0 ELSE 1 END,'FAIL' FROM warehouse_build.fact_order_items
UNION ALL SELECT 'warehouse','unknown core dimensions',count(*),'FAIL' FROM warehouse_build.fact_order_items WHERE customer_key=-1 OR product_key=-1 OR seller_key=-1
UNION ALL SELECT 'warehouse','unknown customer geography',count(*),'WARN' FROM warehouse_build.fact_order_items WHERE customer_geo_key=-1
UNION ALL SELECT 'warehouse','unknown seller geography',count(*),'WARN' FROM warehouse_build.fact_order_items WHERE seller_geo_key=-1
UNION ALL SELECT 'warehouse','missing reviews',count(*),'WARN' FROM warehouse_build.fact_order_items WHERE review_score IS NULL
UNION ALL SELECT 'warehouse','default partition',count(*),'FAIL' FROM warehouse_build.fact_order_items_default
UNION ALL SELECT 'warehouse','row-level financial mismatch',count(*),'FAIL' FROM cleaned_build.order_items i FULL JOIN warehouse_build.fact_order_items f USING(order_id,order_item_id) WHERE i.order_id IS NULL OR f.order_id IS NULL OR i.price IS DISTINCT FROM f.price OR i.freight_value IS DISTINCT FROM f.freight_value
UNION ALL SELECT 'warehouse','dimension mapping mismatch',count(*),'FAIL' FROM warehouse_build.fact_order_items f LEFT JOIN cleaned_build.order_items i USING(order_id,order_item_id) LEFT JOIN cleaned_build.orders o ON o.order_id=f.order_id LEFT JOIN warehouse_build.dim_customers c ON c.customer_key=f.customer_key LEFT JOIN warehouse_build.dim_products p ON p.product_key=f.product_key LEFT JOIN warehouse_build.dim_sellers s ON s.seller_key=f.seller_key LEFT JOIN warehouse_build.dim_date d ON d.date_key=f.purchase_date_key WHERE c.customer_id IS DISTINCT FROM o.customer_id OR p.product_id IS DISTINCT FROM i.product_id OR s.seller_id IS DISTINCT FROM i.seller_id OR d.full_date IS DISTINCT FROM o.order_purchase_timestamp::date OR f.order_status IS DISTINCT FROM o.order_status
UNION ALL SELECT 'warehouse','orphan dimension keys',count(*),'FAIL' FROM warehouse_build.fact_order_items f LEFT JOIN warehouse_build.dim_customers c USING(customer_key) LEFT JOIN warehouse_build.dim_products p USING(product_key) LEFT JOIN warehouse_build.dim_sellers s USING(seller_key) LEFT JOIN warehouse_build.dim_date d ON d.date_key=f.purchase_date_key LEFT JOIN warehouse_build.dim_geolocation cg ON cg.geo_key=f.customer_geo_key LEFT JOIN warehouse_build.dim_geolocation sg ON sg.geo_key=f.seller_geo_key WHERE c.customer_key IS NULL OR p.product_key IS NULL OR s.seller_key IS NULL OR d.date_key IS NULL OR cg.geo_key IS NULL OR sg.geo_key IS NULL
UNION ALL SELECT 'warehouse','review mapping mismatch',count(*),'FAIL' FROM warehouse_build.fact_order_items f LEFT JOIN (SELECT DISTINCT ON(order_id) order_id,review_score FROM cleaned_build.order_reviews ORDER BY order_id,review_answer_timestamp DESC NULLS LAST,review_id,review_score) r USING(order_id) WHERE f.review_score IS DISTINCT FROM r.review_score
UNION ALL SELECT 'warehouse','geography role mismatch',count(*),'FAIL' FROM warehouse_build.fact_order_items f
JOIN cleaned_build.orders o ON o.order_id=f.order_id
JOIN cleaned_build.order_items i ON (i.order_id,i.order_item_id)=(f.order_id,f.order_item_id)
JOIN cleaned_build.customers c ON c.customer_id=o.customer_id
JOIN cleaned_build.sellers s ON s.seller_id=i.seller_id
LEFT JOIN warehouse_build.dim_geolocation cg ON cg.zip_code_prefix=c.customer_zip_code_prefix::text
LEFT JOIN warehouse_build.dim_geolocation sg ON sg.zip_code_prefix=s.seller_zip_code_prefix::text
WHERE f.customer_geo_key IS DISTINCT FROM coalesce(cg.geo_key,-1) OR f.seller_geo_key IS DISTINCT FROM coalesce(sg.geo_key,-1)
UNION ALL SELECT 'warehouse','inconsistent order',count(*),'FAIL' FROM (SELECT order_id FROM warehouse_build.fact_order_items GROUP BY order_id HAVING count(DISTINCT review_score)>1 OR count(review_score) NOT IN (0,count(*)) OR count(DISTINCT purchase_date_key)>1 OR count(DISTINCT order_status)>1) x
 ) SELECT string_agg(test || ': ' || violations, '; ' ORDER BY test) INTO failure_text FROM checks WHERE severity='FAIL' AND violations<>0;
 IF failure_text IS NOT NULL THEN RAISE EXCEPTION 'warehouse quality gate: %', failure_text; END IF;
END $$;