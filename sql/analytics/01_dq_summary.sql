CREATE OR REPLACE VIEW dq.summary AS
SELECT
    DATE_TRUNC('hour', p.ingested_at) AS hour,
    d.reason,
    COUNT(*) AS error_count
FROM dq.rejected_position d
JOIN raw.position p
    ON d.position_id = p.position_id
GROUP BY
    DATE_TRUNC('hour', p.ingested_at),
    d.reason;