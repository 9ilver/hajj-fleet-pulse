BEGIN;

-- Extract the five geographic roles from each plan
CREATE TEMP TABLE zone_source ON COMMIT DROP AS
SELECT
    p.plan_id,
    z.role,
    z.zone_name,
    z.zone_type,
    z.geom
FROM ref.plans p
CROSS JOIN LATERAL (
    VALUES
        (
            'get_parking',
            p.get_parking_name,
            'parking',
            p.get_parking_geom
        ),
        (
            'pickup',
            p.start_point_name,
            'pickup',
            p.start_point_geom
        ),
        (
            'entrance',
            p.entrance_name,
            'entrance',
            p.entrance_polygon
        ),
        (
            'dropoff',
            p.end_point_name,
            'dropoff',
            p.end_geom
        ),
        (
            'set_parking',
            p.set_parking_name,
            'parking',
            p.set_parking_geom
        )
) AS z(role, zone_name, zone_type, geom)
WHERE z.geom IS NOT NULL
AND NOT ST_IsEmpty(z.geom);


-- Prepare geographic zones in meters
CREATE TEMP TABLE zone_prepared ON COMMIT DROP AS
WITH projected AS (
    SELECT
        s.plan_id,
        s.role,
        s.zone_name,
        s.zone_type,
        ST_MakeValid(
            ST_Transform(s.geom, 32637)
        ) AS area,
        CASE
            WHEN s.role = 'entrance'
            THEN ST_Transform(
                p.entrance_point_geom, 32637
            )
            ELSE ST_Centroid(
                ST_Transform(s.geom, 32637)
            )
        END AS key_point
    FROM zone_source s
    JOIN ref.plans p
        ON s.plan_id = p.plan_id
)
SELECT
    plan_id,
    role,
    COALESCE(
        NULLIF(zone_name, ''),
        zone_type
    ) AS zone_name,
    zone_type,
    ST_Normalize(
        CASE
            WHEN key_point IS NULL THEN area
            ELSE ST_Union(
                area,
                ST_Buffer(key_point, 50)
            )
        END
    ) AS geom_utm
FROM projected;


-- Insert unique zones
INSERT INTO ref.zone (
    zone_name,
    zone_type,
    geom,
    geom_utm
)
SELECT
    MIN(s.zone_name),
    s.zone_type,
    ST_Transform(s.geom_utm, 4326),
    s.geom_utm
FROM zone_prepared s
WHERE NOT EXISTS (
    SELECT 1
    FROM ref.zone z
    WHERE z.zone_type = s.zone_type
    AND ST_Equals(z.geom_utm, s.geom_utm)
)
GROUP BY s.zone_type, s.geom_utm;


-- Connect each plan to its zones
INSERT INTO ref.plan_zone (
    plan_id,
    zone_id,
    role
)
SELECT
    s.plan_id,
    z.zone_id,
    s.role
FROM zone_prepared s
JOIN LATERAL (
    SELECT zone_id
    FROM ref.zone z
    WHERE z.zone_type = s.zone_type
    AND ST_Equals(z.geom_utm, s.geom_utm)
    ORDER BY zone_id
    LIMIT 1
) z ON TRUE
ON CONFLICT (plan_id, role) DO NOTHING;

COMMIT;