BEGIN;

-- Remove old foreign keys
ALTER TABLE ref.bus_plan
DROP CONSTRAINT IF EXISTS bus_plan_b_id_fkey,
DROP CONSTRAINT IF EXISTS bus_plan_plan_id_fkey;

-- Add foreign keys to normalized tables
ALTER TABLE ref.bus_plan
ADD CONSTRAINT fk_bus_plan_bus
FOREIGN KEY (b_id)
REFERENCES ref.bus(b_id);

ALTER TABLE ref.bus_plan
ADD CONSTRAINT fk_bus_plan_plan
FOREIGN KEY (plan_id)
REFERENCES ref.plan(plan_id);

COMMIT;