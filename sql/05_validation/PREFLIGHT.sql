SELECT current_database() AS database_name, current_user, current_database()='ecommerce_analytics' AS correct_database;
SELECT nspname,pg_get_userbyid(nspowner) AS owner FROM pg_namespace
WHERE nspname ~ '^(cleaned|warehouse|analytics)(_build|_previous)?$' OR nspname='etl_control';
SELECT to_regclass('etl_control.run_log') AS log_table;
-- When the log table exists, inspect SELECT * FROM etl_control.run_log WHERE status='RUNNING';
