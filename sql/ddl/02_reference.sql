CREATE SCHEMA IF NOT EXISTS ref;

CREATE TABLE IF NOT EXISTS ref.plans (
    plan_id TEXT PRIMARY KEY,
    owner_company_name TEXT,
    owner_office_number TEXT,
    plan_type_name TEXT,
    period TEXT,
    transport_type_name TEXT,
    number_of_buses INTEGER,
    allocated_haj INTEGER,
    timing_start_at TEXT,
    timing_start_at_hijri TEXT,
    timing_end_at TEXT,
    timing_end_at_hijri TEXT,
    get_parking_name TEXT,
    get_parking_geom TEXT,
    set_parking_name TEXT,
    set_parking_geom TEXT,
    start_point_name TEXT,
    start_point_geom TEXT,
    entrance_name TEXT,
    entrance_point_geom TEXT,
    entrance_polygon TEXT,
    end_point_name TEXT,
    end_geom TEXT,
    path_geom TEXT,
    internal_path TEXT,
    updated_at TEXT
);

CREATE TABLE IF NOT EXISTS ref.buses (
    service_company TEXT,
    bus_id BIGINT PRIMARY KEY,
    carrier_code TEXT,
    carrier_name_en TEXT,
    plate TEXT,
    category TEXT,
    seats INTEGER
);