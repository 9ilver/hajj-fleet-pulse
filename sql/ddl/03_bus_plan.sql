CREATE TABLE IF NOT EXISTS ref.bus_plan (
    b_id BIGINT PRIMARY KEY,
    plan_id TEXT NOT NULL,

    FOREIGN KEY (b_id)
        REFERENCES ref.buses(bus_id),

    FOREIGN KEY (plan_id)
        REFERENCES ref.plans(plan_id)
);