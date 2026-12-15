BEGIN;

-- Missing fields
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


-- Invalid coordinates
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'invalid_coordinates'
FROM raw.position
WHERE lt NOT BETWEEN -90 AND 90
   OR ln NOT BETWEEN -180 AND 180
ON CONFLICT DO NOTHING;


-- Zero coordinates
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'zero_coordinates'
FROM raw.position
WHERE lt = 0 AND ln = 0
ON CONFLICT DO NOTHING;


-- Exact duplicate records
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


-- Repeated timestamps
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


-- Unknown bus IDs
INSERT INTO dq.rejected_position (position_id, reason)
SELECT p.position_id, 'unknown_bus'
FROM raw.position p
LEFT JOIN ref.bus b
    ON p.b_id = b.b_id
WHERE b.b_id IS NULL
  AND p.b_id IS NOT NULL
ON CONFLICT DO NOTHING;


-- Invalid speed or heading
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'invalid_speed_heading'
FROM raw.position
WHERE sp < 0
   OR ang NOT BETWEEN 0 AND 359
ON CONFLICT DO NOTHING;


-- Late records
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'late_data'
FROM raw.position
WHERE st - dt > 30000
ON CONFLICT DO NOTHING;


-- Clock skew
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'clock_skew'
FROM raw.position
WHERE dt > st
ON CONFLICT DO NOTHING;


-- Out-of-order records
INSERT INTO dq.rejected_position (position_id, reason)
SELECT position_id, 'out_of_order'
FROM (
    SELECT position_id, dt,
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


-- Impossible jumps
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