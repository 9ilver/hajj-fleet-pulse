UPDATE raw.position p
SET run_no = (
    SELECT r.run_id
    FROM raw.sim_run r
    WHERE r.window_start <= p.dt
    ORDER BY r.window_start DESC
    LIMIT 1
)
WHERE p.run_no IS DISTINCT FROM (
    SELECT r.run_id
    FROM raw.sim_run r
    WHERE r.window_start <= p.dt
    ORDER BY r.window_start DESC
    LIMIT 1
);