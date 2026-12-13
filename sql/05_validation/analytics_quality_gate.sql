DO $$
DECLARE failure_text text;
BEGIN
 WITH checks(stage,test,violations,severity) AS (
SELECT 'analytics','sales view count',abs(count(*)-112650),'FAIL' FROM analytics.vw_sales_obt
UNION ALL SELECT 'analytics','sales view GMV',CASE WHEN sum(total_gmv)=15843553.24 THEN 0 ELSE 1 END,'FAIL' FROM analytics.vw_sales_obt
 ) SELECT string_agg(test || ': ' || violations, '; ' ORDER BY test) INTO failure_text FROM checks WHERE severity='FAIL' AND violations<>0;
 IF failure_text IS NOT NULL THEN RAISE EXCEPTION 'analytics quality gate: %', failure_text; END IF;
END $$;
