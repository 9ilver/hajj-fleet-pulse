# Hajj Fleet Pulse

**Umm Al-Qura University · CEN2901 – Data Engineering**

Hajj Fleet Pulse collects simulated GPS reports from Hajj buses, checks their quality and reconstructs bus movements. The analysis compares transport plans, measures time spent in assigned zones and tests which database indexes help three common queries.

[Project report](docs/report.pdf) · [Plan analysis](docs/final_plan_analysis.csv) · [Benchmark trials and execution plans](docs/index_benchmark_final.csv)

## Team

| Student | Student ID |
|---|---|
| Anas Abdullah Afif | 445003205 |
| Abdulrahman Talal Alqurashi | 445003089 |
| Mohmad Abdulrahman Alghamdi | 445001675 |
| Albaraa Adulqader Alsaedi | 443002385 |

## Local results

The team recorded four local runs. Run 3 ended during a reconnection test. Run 92 included simulated faults. The results include the partial run.

| Run | Raw reports | Accepted | Distinct rejected | Bus–run trajectories |
|---|---:|---:|---:|---:|
| 2 | 153,802 | 153,802 | 0 | 2,044 |
| 3 (partial) | 62,074 | 62,074 | 0 | 1,933 |
| 6 | 153,960 | 153,960 | 0 | 2,044 |
| 92 | 153,739 | 148,874 | 4,865 | 2,039 |
| **Total** | **523,575** | **518,710** | **4,865** | **8,060** |

The reference data covers **2,090 buses**, **57 plans**, **36 geographic zones** and **284 plan–zone assignments**. The pipeline produced **54,831 zone events by role**.

### Data quality and visits

The 11 checks cover missing fields, invalid coordinates, zero coordinates, exact duplicates, repeated timestamps, unknown buses, invalid speed or heading, clock skew, late arrivals, out-of-order reports and impossible jumps. A report can fail multiple rules. The 6,743 reason entries correspond to 4,865 distinct rejected reports (0.93% of all reports).

The pipeline retains original messages in `raw.position` and records reasons in `dq.rejected_position`. It uses the simulation speed factor and run start to convert device timestamps to simulated time. MobilityDB groups accepted positions by bus and run and splits trajectories at gaps over five simulated minutes.

Zone calculations use UTM zone 37N (EPSG:32637). For each bus, the query checks its assigned zones using `whenTrue(tIntersects(br.traj, ST_Buffer(z.geom_utm, 30)))`. Each continuous interval supplies an entry, exit and duration. All 57 plans use the same parking geometry for departure and return within each plan. We count one parking role when comparing time by location. One plan lacks entrance geometry.

### Five slowest plans

The speed of each bus–run is the time-weighted mean from MobilityDB, converted to km/h. Each bus–run contributes equally to its plan average. The [plan export](docs/final_plan_analysis.csv) gives full identifiers, visit counts and durations by role.

| Plan ID prefix | Mean speed (km/h) | Entrance visits | Mean entrance visit (min) | Total entrance time (min) |
|---|---:|---:|---:|---:|
| 3fd4851c | 15.70 | 273 | 1.83 | 500.27 |
| b353a07d | 15.82 | 311 | 1.85 | 574.90 |
| 8a8d01e9 | 16.13 | 319 | 1.81 | 578.70 |
| f43c4008 | 19.33 | 122 | 5.37 | 654.74 |
| 135ffcd1 | 20.47 | 132 | 5.10 | 673.06 |

Entrances accounted for the most cumulative time for each of these plans. The first three had more frequent visits, while the last two averaged over five minutes per visit. Time inside a zone includes moving buses, so these measurements alone cannot establish that queues caused low speeds.

### Index performance

Each condition used one warm-up followed by five measured executions on 518,710 accepted positions. The table compares median execution times from `EXPLAIN (ANALYZE, BUFFERS)`. The last column counts measured executions that actually used the candidate index.

| Query | Candidate | Before (ms) | After (ms) | Time reduction | Index used |
|---|---|---:|---:|---:|---:|
| Bus 100005, run 6, ordered by time | B-tree on (b_id, run_no, sim_ts) | 12.653 | 0.046 | 99.64% | 5/5 |
| Distinct buses within 200 m of a gate | GiST on ST_Transform(geom, 32637) | 175.337 | 27.606 | 84.26% | 5/5 |
| Reports per bus with sp > 5 km/h | B-tree on sp | 51.429 | 46.778 | 9.04% | 0/5 |

The bus query switched to a bitmap index scan and the spatial query used a GiST index scan. The existing unique constraint already supports the bus lookup. About 95.4% of rows passed the speed filter, and PostgreSQL kept a parallel sequential scan in all ten speed trials. **The 9.04% decrease cannot be attributed to the speed index.** Each maintained index consumes storage and adds work to inserts. The GiST expression also requires coordinate transformation.

The [30 measured trials](docs/index_benchmark_final.csv) include JSON plans, shared buffer hits and reads, build times and index sizes. See page 6 of the [report](docs/report.pdf) for the comparison.

## Architecture and repository

![System architecture](docs/Architecture_Diagram.png)

![Reference schema](docs/ER_Diagram.png)

| Directory | Contents |
|---|---|
| `data/` | Reference CSVs and routes |
| `simulator/` | Local bus simulator |
| `ingest/` | Python ingester, bus–plan loader and dependencies |
| `sql/ddl/` | Schemas, tables and constraints |
| `sql/transform/` | Geometry, validation, accepted positions, trajectories and visits |
| `sql/analytics/` | Quality reports, speed analytics and index tests |
| `docs/` | Diagrams, PDF and result exports |
| `tools/` | Stream test utilities |

## Run the project

Use Docker Desktop with Docker Compose, at least 4 GB allocated to Docker, Python 3.11 or later and PowerShell. The database service requires PostgreSQL with PostGIS and MobilityDB. Run commands from the repository root. Keep Arabic reference data and SQL files in UTF-8.

### Resume an existing database

If the containers already exist and the database is populated, start only the database for analysis. Skip the initialization steps below.

```powershell
docker compose start db
docker compose ps
docker compose exec db psql -U student -d transit
```

Inside psql, check the saved results. Type `\q` to return to PowerShell.

```sql
SELECT
  (SELECT COUNT(*) FROM raw.position) AS raw_reports,
  (SELECT COUNT(*) FROM silver.position) AS accepted,
  (SELECT COUNT(DISTINCT position_id) FROM dq.rejected_position) AS rejected,
  (SELECT COUNT(*) FROM mob.bus_run) AS trajectories,
  (SELECT COUNT(*) FROM mob.zone_events) AS role_events;
```

### Fresh setup

Use an empty project database. Some scripts create tables or rebuild derived results. Do not replay the entire sequence against a populated database.

```powershell
docker compose up -d --build
docker compose ps
curl.exe http://localhost:8081/status
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r ingest\requirements.txt
```

Wait for the database and simulator to be ready. Define this helper once in the same PowerShell session.

```powershell
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
function Invoke-FleetSql([string]$Path) {
    Get-Content -LiteralPath $Path -Raw -Encoding UTF8 -ErrorAction Stop |
        docker compose exec -T db psql -X -U student -d transit -v ON_ERROR_STOP=1
    if ($LASTEXITCODE -ne 0) { throw "SQL execution failed in $Path" }
}
```

### 1. Reference data and ingestion

```powershell
Invoke-FleetSql sql/ddl/01_raw.sql
Invoke-FleetSql sql/ddl/02_reference.sql
```

The preceding script creates two staging tables. On a fresh database, run this block once before geometry conversion. Compose mounts the repository’s `data/` directory at `/data` inside the database container. Both imports run in one transaction. If either fails, neither import is committed.

```powershell
$referenceImport = @'
\copy ref.plans (plan_id, owner_company_name, owner_office_number, plan_type_name, period, transport_type_name, number_of_buses, allocated_haj, timing_start_at, timing_start_at_hijri, timing_end_at, timing_end_at_hijri, get_parking_name, get_parking_geom, set_parking_name, set_parking_geom, start_point_name, start_point_geom, entrance_name, entrance_point_geom, entrance_polygon, end_point_name, end_geom, path_geom, internal_path, updated_at) FROM '/data/plans.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy ref.buses (service_company, bus_id, carrier_code, carrier_name_en, plate, category, seats) FROM '/data/buses.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
SELECT (SELECT COUNT(*) FROM ref.plans) AS plans, (SELECT COUNT(*) FROM ref.buses) AS buses;
'@
$referenceImport | docker compose exec -T db psql -X -U student -d transit -v ON_ERROR_STOP=1 --single-transaction -f -
if ($LASTEXITCODE -ne 0) { throw "Reference import failed" }
```

The supplied files contain 57 plans and 2,090 buses. Confirm these counts before continuing. Skip this import if the staging tables already contain the reference data.

```powershell
Invoke-FleetSql sql/transform/01_geometry.sql
Invoke-FleetSql sql/ddl/03_bus_plan.sql
.\.venv\Scripts\python.exe ingest\load_bus_plan.py
Invoke-FleetSql sql/ddl/04_sim_run.sql
Invoke-FleetSql sql/transform/02_fix_run.sql
Invoke-FleetSql sql/ddl/05_run_constraint.sql
.\.venv\Scripts\python.exe ingest\ingester.py
```

The ingester receives `/ws/positions` frames, writes micro-batches, records simulator status and load audits, and reconnects after interruptions. Stop it with Ctrl+C after capture and before offline processing. Fresh runs can produce different IDs, row counts and fault distributions.

### 2. Relational model and data quality

```powershell
Invoke-FleetSql sql/ddl/06_normalized_schema.sql
Invoke-FleetSql sql/transform/03_load_normalized.sql
Invoke-FleetSql sql/ddl/07_bus_plan_normalized.sql
Invoke-FleetSql sql/transform/04_load_bus_plan.sql
Invoke-FleetSql sql/ddl/08_zone.sql
Invoke-FleetSql sql/transform/05_load_zones.sql
Invoke-FleetSql sql/ddl/09_update_bus_plan.sql
Invoke-FleetSql sql/ddl/10_data_quality.sql
Invoke-FleetSql sql/transform/06_data_quality.sql
Invoke-FleetSql sql/transform/07_load_silver.sql
Invoke-FleetSql sql/analytics/01_dq_summary.sql
Invoke-FleetSql sql/analytics/02_dq_report.sql
```

### 3. Trajectories and visits

```powershell
Invoke-FleetSql sql/transform/08_trajectories.sql
Invoke-FleetSql sql/analytics/03_trajectory_stats.sql
Invoke-FleetSql sql/transform/09_zone_events.sql
Invoke-FleetSql sql/analytics/04_zone_report.sql
```

### 4. Analytics and performance

```powershell
Invoke-FleetSql sql/analytics/05_bus_speed.sql
Invoke-FleetSql sql/analytics/06_slowest_plans.sql
```

To regenerate the plan summary in a separate file, run the following PowerShell block.

```powershell
$planQuery = @'
WITH speeds AS (
    SELECT bp.plan_id, AVG(twAvg(speed(br.traj)) * 3.6) AS avg_kmh
    FROM mob.bus_run br
    JOIN ref.bus_plan bp ON br.b_id = bp.b_id
    GROUP BY bp.plan_id
)
SELECT s.plan_id, ROUND(s.avg_kmh::numeric, 2) AS avg_kmh, z.role,
       COUNT(z.event_id) AS visits,
       ROUND((AVG(z.dwell_seconds) / 60)::numeric, 2) AS avg_minutes,
       ROUND((SUM(z.dwell_seconds) / 60)::numeric, 2) AS total_minutes
FROM speeds s LEFT JOIN mob.zone_events z ON s.plan_id = z.plan_id
GROUP BY s.plan_id, s.avg_kmh, z.role
ORDER BY s.avg_kmh, s.plan_id, z.role;
'@
docker compose exec -T db psql -X -U student -d transit --csv -c $planQuery |
    Set-Content .\docs\plan_analysis_rerun.csv -Encoding UTF8
if ($LASTEXITCODE -ne 0) { throw "Plan export failed" }
```

For a new capture, first select a bus and run that exist and verify the gate coordinates in `sql/analytics/07_index_benchmark.sql`. The recorded benchmark uses bus 100005 and run 6. The script aborts on an empty result or unexpected indexes.

Run the benchmark on an idle local database. It takes an exclusive lock on `silver.position`, temporarily removes constraint indexes, measures each candidate and rolls back. The script automatically runs all warm-ups and trials. Save reruns separately to preserve the submitted measurements.

```powershell
Get-Content .\sql\analytics\07_index_benchmark.sql -Raw -Encoding UTF8 |
    docker compose exec -T db psql -X -q -U student -d transit |
    Set-Content .\docs\index_benchmark_rerun.csv -Encoding UTF8
if ($LASTEXITCODE -ne 0) { throw "Benchmark failed" }
$trials = Import-Csv .\docs\index_benchmark_rerun.csv
if ($trials.Count -ne 30) { throw "Expected 30 measured trials" }
$trials | Where-Object { $_.condition -eq 'after' -and $_.trial -eq '1' } |
    Format-Table test_name,before_ms,after_ms,improvement_pct
```

Confirm that psql prints `ROLLBACK verified` with the original row count. Runtime depends on the data, machine and cache state.

### Stop services

```powershell
docker compose stop
```

This preserves the database. Avoid `docker compose down -v` unless you intend to delete the stored database volume.

## Scope and tools

The team did not receive a shared simulator URL. All reported measurements come from the local simulator. The fault test shows which reports the rules rejected. Detection accuracy and full-feed capture on a shared simulator remain unverified.

The project uses Python for ingestion, PostgreSQL and SQL for storage and validation, PostGIS for spatial operations, MobilityDB for trajectories, and Docker Compose for local services. We used ChatGPT to help write and debug SQL, automate the index benchmarks, interpret execution plans, and prepare diagrams, the report and this README.
