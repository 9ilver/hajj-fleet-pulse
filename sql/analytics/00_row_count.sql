WITH received AS (
    SELECT
        DATE_TRUNC('minute', ingested_at) AS minute,
        COUNT(*) AS received_records
    FROM raw.position
    GROUP BY 1
),
expected AS (
    SELECT
        DATE_TRUNC('minute', recorded_at) AS minute,
        ROUND(AVG(active_buses) * 12, 2)
            AS expected_records
    FROM raw.sim_status
    WHERE running = true
    GROUP BY 1
)
SELECT
    e.minute,
    COALESCE(r.received_records, 0) AS received_records,
    e.expected_records,
    ROUND(
        COALESCE(r.received_records, 0) * 100.0
        / NULLIF(e.expected_records, 0), 2
    ) AS reception_percentage
FROM expected e
LEFT JOIN received r
    ON r.minute = e.minute
ORDER BY e.minute;