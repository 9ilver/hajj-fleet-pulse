
BEGIN;

CREATE SCHEMA IF NOT EXISTS mob;

-- Create the table only if it does not exist
CREATE TABLE IF NOT EXISTS mob.bus_run AS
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
GROUP BY b_id, run_no
WITH NO DATA;


-- Add Primary Key if it does not exist
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'mob.bus_run'::regclass
          AND contype = 'p'
    ) THEN
        ALTER TABLE mob.bus_run
        ADD CONSTRAINT bus_run_pkey
        PRIMARY KEY (b_id, run_no);
    END IF;
END $$;


-- Add Foreign Keys if they do not exist
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'fk_trajectory_bus'
          AND conrelid = 'mob.bus_run'::regclass
    ) THEN
        ALTER TABLE mob.bus_run
        ADD CONSTRAINT fk_trajectory_bus
        FOREIGN KEY (b_id)
        REFERENCES ref.bus(b_id);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'fk_trajectory_run'
          AND conrelid = 'mob.bus_run'::regclass
    ) THEN
        ALTER TABLE mob.bus_run
        ADD CONSTRAINT fk_trajectory_run
        FOREIGN KEY (run_no)
        REFERENCES raw.sim_run(run_id);
    END IF;
END $$;


-- Insert new trajectories and update existing ones
INSERT INTO mob.bus_run (b_id, run_no, traj)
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
GROUP BY b_id, run_no

ON CONFLICT (b_id, run_no)
DO UPDATE SET
    traj = EXCLUDED.traj;


-- Spatial-temporal index
CREATE INDEX IF NOT EXISTS idx_bus_run_traj
ON mob.bus_run USING GIST (traj);

COMMIT;
