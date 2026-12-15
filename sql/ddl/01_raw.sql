CREATE SCHEMA IF NOT EXISTS raw;

CREATE TABLE IF NOT EXISTS raw.position (
    position_id BIGSERIAL PRIMARY KEY,
    b_id BIGINT,
    st BIGINT,
    dt BIGINT,
    lt DOUBLE PRECISION,
    ln DOUBLE PRECISION,
    sp REAL,
    ang SMALLINT,
    run_no INTEGER,
    payload JSONB NOT NULL,
    ingested_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS raw.sim_status (
    status_id BIGSERIAL PRIMARY KEY,
    run_no INTEGER,
    window_start BIGINT,
    speed_factor DOUBLE PRECISION,
    active_buses INTEGER,
    running BOOLEAN,
    finished BOOLEAN,
    payload JSONB NOT NULL,
    recorded_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS raw.load_audit (
    batch_id BIGSERIAL PRIMARY KEY,
    batch_time TIMESTAMPTZ DEFAULT NOW(),
    row_count INTEGER NOT NULL,
    first_st BIGINT,
    last_st BIGINT
);