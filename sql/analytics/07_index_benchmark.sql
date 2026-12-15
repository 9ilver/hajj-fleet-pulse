\set ON_ERROR_STOP on
\timing on

BEGIN;

-- Inspect existing indexes
\di silver.*

-- Temporarily remove constraint indexes
ALTER TABLE silver.position
DROP CONSTRAINT position_b_id_run_no_sim_ts_key,
DROP CONSTRAINT position_pkey;


-- =====================================
-- Query 1: Bus reports
-- =====================================

-- Without index
-- Execute once for warm-up and five times for measurement.

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM silver.position
WHERE b_id = 100005
  AND run_no = 6
ORDER BY sim_ts;


-- Create B-tree index
CREATE INDEX idx_position_bus_run_time
ON silver.position (b_id, run_no, sim_ts);

-- Index size
SELECT pg_relation_size(
    'silver.idx_position_bus_run_time'
) AS size_bytes;


-- With index
-- Execute once for warm-up and five times for measurement.

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM silver.position
WHERE b_id = 100005
  AND run_no = 6
ORDER BY sim_ts;

DROP INDEX silver.idx_position_bus_run_time;


-- =====================================
-- Query 2: Spatial search
-- =====================================

-- Without index

EXPLAIN (ANALYZE, BUFFERS)
SELECT DISTINCT b_id
FROM silver.position
WHERE ST_DWithin(
    ST_Transform(geom, 32637),
    ST_SetSRID(
        ST_MakePoint(
            602747.299294014,
            2358941.820093016
        ),
        32637
    ),
    200
);


-- Create GiST index
CREATE INDEX idx_position_geom_utm
ON silver.position
USING GIST (ST_Transform(geom, 32637));

-- Index size
SELECT pg_relation_size(
    'silver.idx_position_geom_utm'
) AS size_bytes;


-- With index

EXPLAIN (ANALYZE, BUFFERS)
SELECT DISTINCT b_id
FROM silver.position
WHERE ST_DWithin(
    ST_Transform(geom, 32637),
    ST_SetSRID(
        ST_MakePoint(
            602747.299294014,
            2358941.820093016
        ),
        32637
    ),
    200
);

DROP INDEX silver.idx_position_geom_utm;


-- =====================================
-- Query 3: Speed filtering
-- =====================================

-- Without index

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    b_id,
    COUNT(*) AS total_reports
FROM silver.position
WHERE sp > 5
GROUP BY b_id;


-- Create speed index
CREATE INDEX idx_position_speed
ON silver.position (sp);

-- Index size
SELECT pg_relation_size(
    'silver.idx_position_speed'
) AS size_bytes;


-- With index

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    b_id,
    COUNT(*) AS total_reports
FROM silver.position
WHERE sp > 5
GROUP BY b_id;

DROP INDEX silver.idx_position_speed;


-- Restore original constraints and indexes
ROLLBACK;

-- Verify original indexes
\di silver.*

-- Verify data integrity
SELECT COUNT(*) FROM silver.position;

\timing off