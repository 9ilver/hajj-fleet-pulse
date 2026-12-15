import os
import requests
import psycopg

API_URL = os.getenv(
    "API_URL", "http://localhost:8081"
)

DB_URL = os.getenv(
    "DB_URL",
    "postgresql://student:student@localhost:5432/transit"
)

LIMIT = 5000
offset = 0
rows = []

# Get buses from REST API
while True:

    response = requests.get(
        f"{API_URL}/buses",
        params={
            "limit": LIMIT,
            "offset": offset
        },
        timeout=30
    )

    response.raise_for_status()
    data = response.json()

    items = data["items"]

    if not items:
        break

    for bus in items:
        rows.append((
            bus["bId"],
            bus["planId"]
        ))

    offset += len(items)

    print(f"Fetched {offset} buses")

    if offset >= data["total"]:
        break

# Insert into PostgreSQL
with psycopg.connect(DB_URL) as conn:

    with conn.cursor() as cur:

        cur.executemany("""
            INSERT INTO ref.bus_plan (b_id, plan_id)
            VALUES (%s, %s)
            ON CONFLICT (b_id)
            DO UPDATE SET plan_id = EXCLUDED.plan_id
        """, rows)

    conn.commit()

print(f"Successfully loaded {len(rows)} bus-plan mappings")