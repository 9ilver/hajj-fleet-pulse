CREATE TABLE IF NOT EXISTS raw.sim_run (
    run_id SERIAL PRIMARY KEY,
    simulator_run_no INTEGER NOT NULL,
    window_start BIGINT NOT NULL UNIQUE,
    speed_factor DOUBLE PRECISION NOT NULL
);

INSERT INTO raw.sim_run (
    simulator_run_no,
    window_start,
    speed_factor
)
SELECT DISTINCT
    run_no,
    window_start,
    speed_factor
FROM raw.sim_status
WHERE window_start IS NOT NULL
ORDER BY window_start
ON CONFLICT (window_start) DO NOTHING;