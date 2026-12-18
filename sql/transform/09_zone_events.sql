
BEGIN;

CREATE TABLE IF NOT EXISTS mob.zone_events (
    event_id BIGSERIAL PRIMARY KEY,

    b_id BIGINT NOT NULL
        REFERENCES ref.bus(b_id),

    run_no INTEGER NOT NULL
        REFERENCES raw.sim_run(run_id),

    plan_id TEXT NOT NULL
        REFERENCES ref.plan(plan_id),

    zone_id INTEGER NOT NULL
        REFERENCES ref.zone(zone_id),

    role TEXT NOT NULL,

    entry_time TIMESTAMPTZ NOT NULL,
    exit_time TIMESTAMPTZ NOT NULL,

    dwell_seconds DOUBLE PRECISION NOT NULL,

    CHECK (exit_time >= entry_time),
    CHECK (dwell_seconds >= 0),

    UNIQUE (
        b_id, run_no, plan_id,
        zone_id, role, entry_time
    )
);

-- Remove old events before recalculation
DELETE FROM mob.zone_events;

-- Extract the exact time intervals inside buffered zones
WITH zone_visits AS (
    SELECT
        br.b_id,
        br.run_no,
        bp.plan_id,
        z.zone_id,
        pz.role,

        whenTrue(
            tIntersects(
                br.traj,
                ST_Buffer(z.geom_utm, 30)
            )
        ) AS periods_inside

    FROM mob.bus_run br

    JOIN ref.bus_plan bp
        ON br.b_id = bp.b_id

    JOIN ref.plan_zone pz
        ON bp.plan_id = pz.plan_id

    JOIN ref.zone z
        ON pz.zone_id = z.zone_id

    WHERE br.traj IS NOT NULL
),

visit_intervals AS (
    SELECT
        v.b_id,
        v.run_no,
        v.plan_id,
        v.zone_id,
        v.role,

        lower(s.visit_span) AS entry_time,
        upper(s.visit_span) AS exit_time

    FROM zone_visits v

    CROSS JOIN LATERAL
        unnest(spans(v.periods_inside))
        AS s(visit_span)

    WHERE v.periods_inside IS NOT NULL
)
-- Calculate and store dwell time
INSERT INTO mob.zone_events (
    b_id,
    run_no,
    plan_id,
    zone_id,
    role,
    entry_time,
    exit_time,
    dwell_seconds
)

SELECT
    b_id,
    run_no,
    plan_id,
    zone_id,
    role,
    entry_time,
    exit_time,

    EXTRACT(EPOCH FROM (
        exit_time - entry_time
    ))

FROM visit_intervals

ON CONFLICT (
    b_id,
    run_no,
    plan_id,
    zone_id,
    role,
    entry_time
)
DO NOTHING;

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_zone_events_bus
ON mob.zone_events (b_id, run_no);

CREATE INDEX IF NOT EXISTS idx_zone_events_zone
ON mob.zone_events (zone_id, entry_time);

COMMIT;
