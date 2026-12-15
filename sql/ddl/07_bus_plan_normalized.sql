BEGIN;

-- Normalized bus table
CREATE TABLE IF NOT EXISTS ref.bus (
    b_id BIGINT PRIMARY KEY,
    company_id INTEGER NOT NULL,
    carrier_id INTEGER NOT NULL,
    plate TEXT NOT NULL UNIQUE,
    category TEXT NOT NULL,
    seats INTEGER NOT NULL CHECK (seats > 0),

    FOREIGN KEY (company_id)
        REFERENCES ref.company(company_id),

    FOREIGN KEY (carrier_id)
        REFERENCES ref.carrier(carrier_id)
);

-- Normalized plan table
CREATE TABLE IF NOT EXISTS ref.plan (
    plan_id TEXT PRIMARY KEY,
    office_id INTEGER NOT NULL,
    plan_type_id INTEGER NOT NULL,
    transport_type_id INTEGER NOT NULL,
    period TEXT,
    number_of_buses INTEGER CHECK (number_of_buses >= 0),
    allocated_haj INTEGER CHECK (allocated_haj >= 0),
    timing_start_at TEXT,
    timing_start_at_hijri TEXT,
    timing_end_at TEXT,
    timing_end_at_hijri TEXT,
    path_geom geometry(Geometry, 4326),
    internal_path geometry(Geometry, 4326),
    updated_at TEXT,

    FOREIGN KEY (office_id)
        REFERENCES ref.office(office_id),

    FOREIGN KEY (plan_type_id)
        REFERENCES ref.plan_type(plan_type_id),

    FOREIGN KEY (transport_type_id)
        REFERENCES ref.transport_type(transport_type_id)
);

COMMIT;