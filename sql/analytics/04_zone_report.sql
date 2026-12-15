SELECT
    run_no,
    role,
    COUNT(*) AS total_visits,
    COUNT(DISTINCT b_id) AS total_buses,

    ROUND(
        AVG(dwell_seconds)::numeric / 60, 2
    ) AS avg_dwell_minutes,

    ROUND(
        MIN(dwell_seconds)::numeric / 60, 2
    ) AS min_dwell_minutes,

    ROUND(
        MAX(dwell_seconds)::numeric / 60, 2
    ) AS max_dwell_minutes,

    ROUND(
        SUM(dwell_seconds)::numeric / 60, 2
    ) AS total_dwell_minutes

FROM mob.zone_events
GROUP BY run_no, role
ORDER BY run_no, role;