BEGIN;

INSERT INTO silver.position (
    position_id,
    b_id,
    run_no,
    st,
    dt,
    lt,
    ln,
    sp,
    ang,
    sim_ts,
    geom
)
SELECT
    p.position_id,
    p.b_id,
    p.run_no,
    p.st,
    p.dt,
    p.lt,
    p.ln,
    p.sp,
    p.ang,

    TO_TIMESTAMP(
        (
            r.window_start
            + (p.dt - r.window_start)
            * r.speed_factor
        ) / 1000.0
    ) AS sim_ts,

    ST_SetSRID(
        ST_MakePoint(p.ln, p.lt),
        4326
    ) AS geom

FROM raw.position p
JOIN raw.sim_run r
    ON p.run_no = r.run_id

WHERE NOT EXISTS (
    SELECT 1
    FROM dq.rejected_position d
    WHERE d.position_id = p.position_id
)

ON CONFLICT (position_id) DO NOTHING;

COMMIT;