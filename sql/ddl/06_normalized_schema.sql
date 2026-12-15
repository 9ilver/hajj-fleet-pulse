-- Company table
CREATE TABLE IF NOT EXISTS ref.company (
    company_id SERIAL PRIMARY KEY,
    company_name TEXT NOT NULL UNIQUE
);

-- Office table
CREATE TABLE IF NOT EXISTS ref.office (
    office_id SERIAL PRIMARY KEY,
    office_number TEXT NOT NULL,
    company_id INTEGER NOT NULL,

    FOREIGN KEY (company_id)
        REFERENCES ref.company(company_id),

    UNIQUE (company_id, office_number)
);

-- Carrier table
CREATE TABLE IF NOT EXISTS ref.carrier (
    carrier_id SERIAL PRIMARY KEY,
    carrier_code TEXT NOT NULL UNIQUE,
    carrier_name TEXT NOT NULL
);

-- Plan type table
CREATE TABLE IF NOT EXISTS ref.plan_type (
    plan_type_id SERIAL PRIMARY KEY,
    plan_type_name TEXT NOT NULL UNIQUE
);

-- Transport type table
CREATE TABLE IF NOT EXISTS ref.transport_type (
    transport_type_id SERIAL PRIMARY KEY,
    transport_type_name TEXT NOT NULL UNIQUE
);