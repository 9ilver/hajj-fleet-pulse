BEGIN;
-- Average speed and distance per bus and run

CREATE OR REPLACE VIEW mob.bus_speed AS
SELECT
    b_id,
    run_no,
    ROUND((twAvg(speed(traj)) * 3.6)::numeric, 1)
        AS avg_kmh,
    ROUND((length(traj) / 1000)::numeric, 1)
        AS km
FROM mob.bus_run;


-- Average unrounded bus-run speeds before rounding the plan result.
-- Preserve the original distance metric based on displayed bus-run km.

CREATE OR REPLACE VIEW mob.plan_speed AS
SELECT
    p.plan_id,
    c.company_name,
    o.office_number,
    pt.plan_type_name,
    COUNT(DISTINCT s.b_id) AS total_buses,
    COUNT(*) AS total_trajectories,
    ROUND(AVG(twAvg(speed(s.traj)) * 3.6)::numeric, 2) AS avg_kmh,
    ROUND(AVG(ROUND((length(s.traj) / 1000)::numeric, 1)), 2) AS avg_distance_km
FROM mob.bus_run s
JOIN ref.bus_plan bp
    ON s.b_id = bp.b_id
JOIN ref.plan p
    ON bp.plan_id = p.plan_id
JOIN ref.office o
    ON p.office_id = o.office_id
JOIN ref.company c
    ON o.company_id = c.company_id
JOIN ref.plan_type pt
    ON p.plan_type_id = pt.plan_type_id
GROUP BY
    p.plan_id,
    c.company_name,
    o.office_number,
    pt.plan_type_name;


-- Five slowest plans

SELECT *
FROM mob.plan_speed
WHERE avg_kmh IS NOT NULL
ORDER BY avg_kmh, plan_id
LIMIT 5;
COMMIT;
