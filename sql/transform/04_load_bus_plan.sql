BEGIN;

-- Load normalized bus data
INSERT INTO ref.bus (
    b_id,
    company_id,
    carrier_id,
    plate,
    category,
    seats
)
SELECT
    b.bus_id,
    c.company_id,
    cr.carrier_id,
    b.plate,
    b.category,
    b.seats
FROM ref.buses b
JOIN ref.company c
    ON b.service_company = c.company_name
JOIN ref.carrier cr
    ON b.carrier_code = cr.carrier_code
ON CONFLICT (b_id) DO NOTHING;


-- Load normalized plan data
INSERT INTO ref.plan (
    plan_id,
    office_id,
    plan_type_id,
    transport_type_id,
    period,
    number_of_buses,
    allocated_haj,
    timing_start_at,
    timing_start_at_hijri,
    timing_end_at,
    timing_end_at_hijri,
    path_geom,
    internal_path,
    updated_at
)
SELECT
    p.plan_id,
    o.office_id,
    pt.plan_type_id,
    tt.transport_type_id,
    p.period,
    p.number_of_buses,
    p.allocated_haj,
    p.timing_start_at,
    p.timing_start_at_hijri,
    p.timing_end_at,
    p.timing_end_at_hijri,
    p.path_geom,
    p.internal_path,
    p.updated_at
FROM ref.plans p
JOIN ref.company c
    ON p.owner_company_name = c.company_name
JOIN ref.office o
    ON p.owner_office_number = o.office_number
    AND c.company_id = o.company_id
JOIN ref.plan_type pt
    ON p.plan_type_name = pt.plan_type_name
JOIN ref.transport_type tt
    ON p.transport_type_name = tt.transport_type_name
ON CONFLICT (plan_id) DO NOTHING;

COMMIT;