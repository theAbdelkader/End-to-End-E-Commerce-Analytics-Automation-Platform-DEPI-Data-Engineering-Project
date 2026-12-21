DO $run$
DECLARE rid bigint; 
BEGIN
  IF current_database() <> 'ecommerce_analytics' THEN RAISE EXCEPTION 'Wrong project database'; END IF;
  SELECT run_id INTO STRICT rid FROM etl_control.run_log WHERE status='RUNNING' FOR UPDATE;
  UPDATE etl_control.run_log SET status='FAILED',finished_at=clock_timestamp() WHERE run_id=rid;
END $run$;
