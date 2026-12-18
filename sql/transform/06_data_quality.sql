
BEGIN;

-- 1. Missing fields
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'missing_fields'
FROM raw.position
WHERE b_id IS NULL
   OR st IS NULL
   OR dt IS NULL
   OR lt IS NULL
   OR ln IS NULL
   OR sp IS NULL
   OR ang IS NULL
   OR run_no IS NULL
ON CONFLICT DO NOTHING;


-- 2. Invalid coordinates
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'invalid_coordinates'
FROM raw.position
WHERE lt NOT BETWEEN -90 AND 90
   OR ln NOT BETWEEN -180 AND 180
ON CONFLICT DO NOTHING;


-- 3. Zero coordinates
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'zero_coordinates'
FROM raw.position
WHERE lt = 0 AND ln = 0
ON CONFLICT DO NOTHING;


-- 4. Exact duplicate records
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'duplicate'
FROM (
    SELECT position_id,
           ROW_NUMBER() OVER (
               PARTITION BY run_no, payload
               ORDER BY position_id
           ) AS rn
    FROM raw.position
) d
WHERE rn > 1
ON CONFLICT DO NOTHING;


-- 5. Repeated timestamps
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'repeated_timestamp'
FROM (
    SELECT position_id,
           ROW_NUMBER() OVER (
               PARTITION BY b_id, run_no, dt
               ORDER BY position_id
           ) AS rn
    FROM raw.position
    WHERE b_id IS NOT NULL
      AND run_no IS NOT NULL
      AND dt IS NOT NULL
) d
WHERE rn > 1
ON CONFLICT DO NOTHING;


-- 6. Unknown bus IDs
INSERT INTO dq.rejected_position (position_id, reason)
SELECT p.position_id, 'unknown_bus'
FROM raw.position p
LEFT JOIN ref.bus b
    ON p.b_id = b.b_id
WHERE b.b_id IS NULL
  AND p.b_id IS NOT NULL
ON CONFLICT DO NOTHING;


-- 7. Invalid speed or heading
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'invalid_speed_heading'
FROM raw.position
WHERE sp < 0
   OR ang NOT BETWEEN 0 AND 359
ON CONFLICT DO NOTHING;


-- 8. Clock skew
WITH skewed_buses AS (
    SELECT b_id, run_no
    FROM raw.position
    WHERE b_id IS NOT NULL
      AND run_no IS NOT NULL
      AND st IS NOT NULL
      AND dt IS NOT NULL
    GROUP BY b_id, run_no
    HAVING COUNT(*) >= 10
       AND COUNT(*) FILTER (
           WHERE ABS((st - dt) - 500) >= 60000
       )::numeric / COUNT(*) >= 0.80
)
INSERT INTO dq.rejected_position (position_id, reason)
SELECT p.position_id, 'clock_skew'
FROM raw.position p
JOIN skewed_buses s
    ON p.b_id = s.b_id
   AND p.run_no = s.run_no
WHERE ABS((p.st - p.dt) - 500) >= 60000
ON CONFLICT DO NOTHING;


-- 9. Late records
INSERT INTO dq.rejected_position (position_id, reason)
SELECT p.position_id, 'late_data'
FROM raw.position p
WHERE p.st - p.dt > 30000
  AND NOT EXISTS (
      SELECT 1
      FROM raw.position cp
      JOIN dq.rejected_position cd
        ON cd.position_id = cp.position_id
       AND cd.reason = 'clock_skew'
      WHERE cp.b_id = p.b_id
        AND cp.run_no = p.run_no
  )
ON CONFLICT DO NOTHING;


-- 10. Out-of-order records
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'out_of_order'
FROM (
    SELECT position_id,
           dt,
           MAX(dt) OVER (
               PARTITION BY b_id, run_no
               ORDER BY position_id
               ROWS BETWEEN UNBOUNDED PRECEDING
               AND 1 PRECEDING
           ) AS previous_dt
    FROM raw.position
) d
WHERE dt < previous_dt
ON CONFLICT DO NOTHING;


-- 11. Impossible jumps
WITH valid_positions AS (
    SELECT
        p.position_id,
        p.b_id,
        p.run_no,
        p.dt,
        r.speed_factor,
        ST_SetSRID(
            ST_MakePoint(p.ln, p.lt), 4326
        )::geography AS geom
    FROM raw.position p
    JOIN raw.sim_run r
        ON p.run_no = r.run_id
    WHERE NOT EXISTS (
        SELECT 1
        FROM dq.rejected_position d
        WHERE d.position_id = p.position_id
    )
),
ordered_positions AS (
    SELECT *,
        LAG(geom) OVER w AS previous_geom,
        LAG(dt) OVER w AS previous_dt
    FROM valid_positions
    WINDOW w AS (
        PARTITION BY b_id, run_no
        ORDER BY dt, position_id
    )
)
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'impossible_jump'
FROM ordered_positions
WHERE dt > previous_dt
  AND ST_Distance(geom, previous_geom)
      / NULLIF(
          (dt - previous_dt)
          * speed_factor / 1000.0, 0
      ) * 3.6 > 150
ON CONFLICT DO NOTHING;

COMMIT;
