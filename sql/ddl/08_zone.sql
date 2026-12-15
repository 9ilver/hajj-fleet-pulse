BEGIN;

-- Geographic zones
CREATE TABLE IF NOT EXISTS ref.zone (
    zone_id SERIAL PRIMARY KEY,
    zone_name TEXT NOT NULL,
    zone_type TEXT NOT NULL,
    geom geometry(Geometry, 4326) NOT NULL,
    geom_utm geometry(Geometry, 32637) NOT NULL,

    CHECK (
        zone_type IN (
            'parking',
            'pickup',
            'entrance',
            'dropoff'
        )
    )
);

-- Connect plans to geographic zones
CREATE TABLE IF NOT EXISTS ref.plan_zone (
    plan_id TEXT NOT NULL,
    zone_id INTEGER NOT NULL,
    role TEXT NOT NULL,

    PRIMARY KEY (plan_id, role),

    FOREIGN KEY (plan_id)
        REFERENCES ref.plan(plan_id),

    FOREIGN KEY (zone_id)
        REFERENCES ref.zone(zone_id),

    CHECK (
        role IN (
            'get_parking',
            'pickup',
            'entrance',
            'dropoff',
            'set_parking'
        )
    )
);

-- Spatial indexes
CREATE INDEX IF NOT EXISTS idx_zone_geom
ON ref.zone USING GIST (geom);

CREATE INDEX IF NOT EXISTS idx_zone_geom_utm
ON ref.zone USING GIST (geom_utm);

COMMIT;