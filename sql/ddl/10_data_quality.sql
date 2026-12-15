BEGIN;

CREATE SCHEMA IF NOT EXISTS silver;
CREATE SCHEMA IF NOT EXISTS dq;

-- Clean GPS positions
CREATE TABLE IF NOT EXISTS silver.position (
    position_id BIGINT PRIMARY KEY
        REFERENCES raw.position(position_id),

    b_id BIGINT NOT NULL
        REFERENCES ref.bus(b_id),

    run_no INTEGER NOT NULL
        REFERENCES raw.sim_run(run_id),

    st BIGINT NOT NULL,
    dt BIGINT NOT NULL,

    lt DOUBLE PRECISION NOT NULL
        CHECK (lt BETWEEN -90 AND 90),

    ln DOUBLE PRECISION NOT NULL
        CHECK (ln BETWEEN -180 AND 180),

    sp REAL NOT NULL CHECK (sp >= 0),

    ang SMALLINT NOT NULL
        CHECK (ang BETWEEN 0 AND 359),

    sim_ts TIMESTAMPTZ NOT NULL,

    geom geometry(Point, 4326) NOT NULL,

    CHECK (lt <> 0 OR ln <> 0),

    UNIQUE (b_id, run_no, sim_ts)
);

-- Rejected GPS positions
CREATE TABLE IF NOT EXISTS dq.rejected_position (
    position_id BIGINT NOT NULL
        REFERENCES raw.position(position_id),

    reason TEXT NOT NULL,

    rejected_at TIMESTAMPTZ DEFAULT NOW(),

    PRIMARY KEY (position_id, reason)
);

COMMIT;