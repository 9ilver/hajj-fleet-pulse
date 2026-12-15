BEGIN;

CREATE SCHEMA IF NOT EXISTS mob;

CREATE TABLE mob.bus_run AS
SELECT
    b_id,
    run_no,

    transform(
        tgeompointSeqSetGaps(
            array_agg(
                tgeompoint(geom, sim_ts)
                ORDER BY sim_ts
            ),
            INTERVAL '5 minutes'
        ),
        32637
    ) AS traj

FROM silver.position
GROUP BY b_id, run_no;


-- Primary Key
ALTER TABLE mob.bus_run
ADD PRIMARY KEY (b_id, run_no);


-- Foreign Keys
ALTER TABLE mob.bus_run
ADD CONSTRAINT fk_trajectory_bus
FOREIGN KEY (b_id)
REFERENCES ref.bus(b_id);

ALTER TABLE mob.bus_run
ADD CONSTRAINT fk_trajectory_run
FOREIGN KEY (run_no)
REFERENCES raw.sim_run(run_id);


-- Spatial-temporal index
CREATE INDEX idx_bus_run_traj
ON mob.bus_run USING GIST (traj);

COMMIT;