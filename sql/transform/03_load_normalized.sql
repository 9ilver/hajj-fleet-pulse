BEGIN;

-- Load companies
INSERT INTO ref.company (company_name)
SELECT DISTINCT owner_company_name
FROM ref.plans
ON CONFLICT (company_name) DO NOTHING;


-- Load offices
INSERT INTO ref.office (office_number, company_id)
SELECT DISTINCT
    p.owner_office_number,
    c.company_id
FROM ref.plans p
JOIN ref.company c
    ON p.owner_company_name = c.company_name
ON CONFLICT (company_id, office_number) DO NOTHING;


-- Load carriers
INSERT INTO ref.carrier (carrier_code, carrier_name)
SELECT DISTINCT carrier_code, carrier_name_en
FROM ref.buses
ON CONFLICT (carrier_code) DO NOTHING;


-- Load plan types
INSERT INTO ref.plan_type (plan_type_name)
SELECT DISTINCT plan_type_name
FROM ref.plans
ON CONFLICT (plan_type_name) DO NOTHING;


-- Load transport types
INSERT INTO ref.transport_type (transport_type_name)
SELECT DISTINCT transport_type_name
FROM ref.plans
ON CONFLICT (transport_type_name) DO NOTHING;

COMMIT;