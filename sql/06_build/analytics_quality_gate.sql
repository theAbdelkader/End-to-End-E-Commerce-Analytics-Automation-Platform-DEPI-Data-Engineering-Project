DO $$
DECLARE failure_text text;
BEGIN
 WITH checks(stage,test,violations,severity) AS (
SELECT 'analytics','sales view count',abs(count(*)-112650),'FAIL' FROM analytics_build.vw_sales_obt
UNION ALL SELECT 'analytics','sales view GMV',CASE WHEN sum(total_gmv)=15843553.24 THEN 0 ELSE 1 END,'FAIL' FROM analytics_build.vw_sales_obt
UNION ALL SELECT 'analytics','monthly review or GMV drift',count(*),'FAIL' FROM analytics_build.vw_monthly_kpis m FULL JOIN (
 SELECT yr,mo,round(avg(score),2) AS rating,sum(gmv) AS gmv,count(*) AS orders,sum(units) AS units FROM (
 SELECT extract(year FROM purchase_date) yr,extract(month FROM purchase_date) mo,order_id,min(review_score) score,sum(total_gmv) gmv,count(*) units FROM analytics_build.vw_sales_obt WHERE order_status NOT IN ('canceled','unavailable') GROUP BY 1,2,3
 ) x GROUP BY yr,mo
) e ON m.year=e.yr AND m.month=e.mo WHERE m.avg_review_score IS DISTINCT FROM e.rating OR m.total_gmv IS DISTINCT FROM e.gmv OR m.total_orders IS DISTINCT FROM e.orders OR m.total_items IS DISTINCT FROM e.units
 ) SELECT string_agg(test || ': ' || violations, '; ' ORDER BY test) INTO failure_text FROM checks WHERE severity='FAIL' AND violations<>0;
 IF failure_text IS NOT NULL THEN RAISE EXCEPTION 'analytics quality gate: %', failure_text; END IF;
END $$;