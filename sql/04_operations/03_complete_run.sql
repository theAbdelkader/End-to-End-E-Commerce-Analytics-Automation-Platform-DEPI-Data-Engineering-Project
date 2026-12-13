UPDATE etl_control.run_log SET status='SUCCESS', finished_at=now() WHERE status='RUNNING';
