CREATE OR REPLACE VIEW mob.trajectory_stats AS
SELECT
    b_id,
    run_no,
    startTimestamp(traj) AS start_time,
    endTimestamp(traj) AS end_time,
    duration(traj) AS trip_duration,

    ROUND(
        (EXTRACT(EPOCH FROM duration(traj))
        / 60.0)::numeric, 2
    ) AS duration_minutes,

    ROUND(
        length(traj)::numeric / 1000, 2
    ) AS distance_km,

    ROUND(
        (
            length(traj) * 3.6
            / NULLIF(
                EXTRACT(EPOCH FROM duration(traj)), 0
            )
        )::numeric, 2
    ) AS avg_speed_kmh

FROM mob.bus_run;