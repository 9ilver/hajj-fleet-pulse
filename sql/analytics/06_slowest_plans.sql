WITH slowest_plans AS (
    SELECT *
    FROM mob.plan_speed
    WHERE avg_kmh IS NOT NULL
    ORDER BY avg_kmh, plan_id
    LIMIT 5
)
SELECT
    s.plan_id,
    s.company_name,
    s.office_number,
    s.plan_type_name,
    s.avg_kmh,
    CASE
        WHEN e.role = 'get_parking'
        THEN 'parking'
        ELSE e.role
    END AS zone_role,

    COUNT(*) AS total_visits,

    ROUND(
        AVG(e.dwell_seconds)::numeric / 60, 2
    ) AS avg_dwell_minutes,

    ROUND(
        SUM(e.dwell_seconds)::numeric / 60, 2
    ) AS total_dwell_minutes

FROM slowest_plans s
JOIN mob.zone_events e
    ON s.plan_id = e.plan_id

WHERE e.role <> 'set_parking'

GROUP BY
    s.plan_id,
    s.company_name,
    s.office_number,
    s.plan_type_name,
    s.avg_kmh,
    zone_role

ORDER BY
    s.avg_kmh,
    s.plan_id,
    total_dwell_minutes DESC;