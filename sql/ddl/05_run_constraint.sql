ALTER TABLE raw.position
ADD CONSTRAINT fk_position_run
FOREIGN KEY (run_no)
REFERENCES raw.sim_run(run_id);