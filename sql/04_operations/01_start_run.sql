DO $run$
DECLARE rid bigint; 
BEGIN
  IF current_database() <> 'ecommerce_analytics' THEN RAISE EXCEPTION 'Wrong project database'; END IF;
  CREATE SCHEMA IF NOT EXISTS etl_control;
CREATE TABLE IF NOT EXISTS etl_control.run_log (run_id bigserial PRIMARY KEY, started_at timestamptz DEFAULT now(), finished_at timestamptz, status text NOT NULL);
  CREATE UNIQUE INDEX IF NOT EXISTS one_running_olist ON etl_control.run_log(status) WHERE status='RUNNING';
  INSERT INTO etl_control.run_log(status) VALUES ('RUNNING') RETURNING run_id INTO rid;
END $run$;
