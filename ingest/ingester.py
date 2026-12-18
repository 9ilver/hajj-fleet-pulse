import json
import asyncio
import logging
import os
import time
import requests
import psycopg
import websockets

from websockets.exceptions import WebSocketException
from psycopg.types.json import Jsonb


# Configuration
API_URL = os.getenv(
    "API_URL", "http://localhost:8081"
)

WS_URL = os.getenv(
    "WS_URL", "ws://localhost:8081/ws/positions"
)

DB_URL = os.getenv(
    "DB_URL",
    "postgresql://student:student@localhost:5432/transit"
)

BATCH_SIZE = 1000
BATCH_INTERVAL = 2
STATUS_INTERVAL = 60
CHECK_INTERVAL = 5


# Logging configuration
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s",
    handlers=[
        logging.FileHandler(
            "ingester.log", encoding="utf-8"
        ),
        logging.StreamHandler()
    ]
)

batch = []
runs = {}


# Get simulator status
def get_status():

    response = requests.get(
        f"{API_URL}/status",
        timeout=10
    )

    response.raise_for_status()

    return response.json()


# Save simulator status and register simulation run
def save_status(conn, status):

    run_no = status["runs"]
    window_start = status["windowStart"]
    speed_factor = status["speedFactor"]
    if window_start is None:
        return None
    with conn.transaction():

        result = conn.execute("""
            INSERT INTO raw.sim_run (
                simulator_run_no,
                window_start,
                speed_factor
            )
            VALUES (%s, %s, %s)
            ON CONFLICT (window_start)
            DO UPDATE SET
                speed_factor = EXCLUDED.speed_factor
            RETURNING run_id
        """, (
            run_no,
            window_start,
            speed_factor
        ))

        run_id = result.fetchone()[0]

        conn.execute("""
            INSERT INTO raw.sim_status (
                run_no,
                window_start,
                speed_factor,
                active_buses,
                running,
                finished,
                payload
            )
            VALUES (%s, %s, %s, %s, %s, %s, %s)
        """, (
            run_no,
            window_start,
            speed_factor,
            status.get("activeBuses"),
            status.get("running"),
            status.get("finished"),
            Jsonb(status)
        ))

    runs[run_id] = (
        window_start,
        speed_factor
    )

    return run_id


# Find the correct internal simulation run
def find_run(dt):

    if dt is None:
        return None

    candidates = [
        (start, run_id)
        for run_id, (start, factor) in runs.items()
        if start is not None and start <= dt
    ]

    return max(candidates)[1] if candidates else None


# Correct previously assigned run numbers
def fix_runs(conn):

    with conn.transaction():

        result = conn.execute("""
            UPDATE raw.position p
            SET run_no = (
                SELECT r.run_id
                FROM raw.sim_run r
                WHERE r.window_start <= p.dt
                ORDER BY r.window_start DESC
                LIMIT 1
            )
            WHERE p.run_no IS DISTINCT FROM (
                SELECT r.run_id
                FROM raw.sim_run r
                WHERE r.window_start <= p.dt
                ORDER BY r.window_start DESC
                LIMIT 1
            )
        """)

    logging.info(
        "Corrected %s run numbers",
        result.rowcount
    )


# Save GPS records in micro-batches
def save_batch(conn):

    if not batch:
        return

    rows = []

    for record in batch:

        rows.append((
            record.get("bId"),
            record.get("st"),
            record.get("dt"),
            record.get("lt"),
            record.get("ln"),
            record.get("sp"),
            record.get("ang"),
            find_run(record.get("dt")),
            Jsonb(record)
        ))

    timestamps = [
        row[1] for row in rows
        if row[1] is not None
    ]

    with conn.transaction():

        with conn.cursor() as cur:

            cur.executemany("""
                INSERT INTO raw.position (
                    b_id,
                    st,
                    dt,
                    lt,
                    ln,
                    sp,
                    ang,
                    run_no,
                    payload
                )
                VALUES (
                    %s, %s, %s, %s, %s,
                    %s, %s, %s, %s
                )
            """, rows)

            cur.execute("""
                INSERT INTO raw.load_audit (
                    row_count,
                    first_st,
                    last_st
                )
                VALUES (%s, %s, %s)
            """, (
                len(rows),
                min(timestamps) if timestamps else None,
                max(timestamps) if timestamps else None
            ))

    logging.info(
        "Saved %s records",
        len(rows)
    )

    batch.clear()


# Main ingester
async def main():

    delay = 1
    current_run = None

    with psycopg.connect(
        DB_URL,
        autocommit=True
    ) as conn:

        # Load previously registered simulation runs
        for run_id, start, factor in conn.execute("""
            SELECT
                run_id,
                window_start,
                speed_factor
            FROM raw.sim_run
            ORDER BY window_start
        """):

            runs[run_id] = (start, factor)

        logging.info("Connected to PostgreSQL")

        while True:

            try:

                # Read and save simulator status
                status = await asyncio.to_thread(
                    get_status
                )

                internal_run_id = save_status(
                    conn, status
                )

                current_run = status["windowStart"]

                logging.info(
                    "Current internal run ID: %s",
                    internal_run_id
                )

                fix_runs(conn)

                last_status = time.monotonic()
                last_check = time.monotonic()

                # Connect to WebSocket
                async with websockets.connect(
                    WS_URL,
                    ping_interval=20,
                    ping_timeout=20,
                    open_timeout=10
                ) as ws:

                    logging.info(
                        "Connected to simulator"
                    )

                    delay = 1
                    last_batch = time.monotonic()

                    while True:

                        try:

                            message = await asyncio.wait_for(
                                ws.recv(),
                                timeout=1
                            )

                            frame = json.loads(message)

                            # Flatten position records
                            for record in frame.get(
                                "positions", {}
                            ).values():

                                batch.append(record)

                        except asyncio.TimeoutError:
                            pass

                        now = time.monotonic()

                        # Check simulation status
                        if now - last_check >= CHECK_INTERVAL:

                            status = await asyncio.to_thread(
                                get_status
                            )

                            last_check = time.monotonic()

                            new_run = status["windowStart"]

                            # Detect a new simulation
                            if new_run != current_run:

                                internal_run_id = save_status(
                                    conn, status
                                )

                                logging.info(
                                    "New simulation detected. "
                                    "Internal run ID: %s",
                                    internal_run_id
                                )

                                current_run = new_run

                                fix_runs(conn)

                                last_status = time.monotonic()

                            # Save status every minute
                            elif (
                                now - last_status
                                >= STATUS_INTERVAL
                            ):

                                save_status(conn, status)

                                last_status = time.monotonic()

                        # Save GPS records in batches
                        if current_run is not None and (
                            len(batch) >= BATCH_SIZE
                            or now - last_batch
                            >= BATCH_INTERVAL
                        ):

                            save_batch(conn)

                            last_batch = time.monotonic()

                        # Handle simulation completion
                        if status.get("finished"):

                            save_batch(conn)

                            # Continue listening for late data
                            # or another simulation run.

            except (
                OSError,
                TimeoutError,
                WebSocketException,
                requests.exceptions.RequestException
            ) as error:

                save_batch(conn)

                logging.warning(
                    "Disconnected: %s. Retry in %s seconds",
                    error,
                    delay
                )

                await asyncio.sleep(delay)

                delay = min(delay * 2, 60)

            finally:

                save_batch(conn)


# Start program
if __name__ == "__main__":

    try:

        asyncio.run(main())

    except KeyboardInterrupt:

        logging.info("Ingester stopped")