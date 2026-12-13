CREATE SCHEMA IF NOT EXISTS etl_control;
CREATE TABLE IF NOT EXISTS etl_control.run_log (run_id bigserial PRIMARY KEY, started_at timestamptz DEFAULT now(), finished_at timestamptz, status text NOT NULL);
UPDATE etl_control.run_log SET status='FAILED', finished_at=now() WHERE status='RUNNING';
INSERT INTO etl_control.run_log(status) VALUES ('RUNNING');
