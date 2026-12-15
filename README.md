# Hajj Fleet Pulse

**Umm Al-Qura University**

**Course:** CEN2901 – Data Engineering

## Team Members

| Student Name | Student ID |
|---|---|
| Anas Abdullah Afif | 445003205 |
| Abdulrahman Talal Alqurashi | 445003089 |
| Mohmad Abdulrahman Alghamdi | 445001675 |
| Albaraa Adulqader Alsaedi | 443002385 |

---

## 1. Project Overview

Hajj Fleet Pulse is a data engineering pipeline designed to collect, validate, transform, and analyze GPS data from buses operating during Hajj.

The project uses Python, PostgreSQL, PostGIS, MobilityDB, Docker, and SQL to analyze bus trajectories, zone visits, transportation plans, and database query performance.

## 2. Requirements

- Docker Desktop with Docker Compose
- Python 3.11 or newer
- At least 4 GB of memory allocated to Docker
- Windows PowerShell or an equivalent terminal
- PostgreSQL with PostGIS and MobilityDB

## 3. System Architecture

Bus Simulator → Python Ingester → Raw Layer → Data Quality Validation → Silver Layer → MobilityDB Trajectories → Analytics and Reports

### Architecture Diagram

![System Architecture](docs/Architecture_Diagram.png)

### ER Diagram

![ER Diagram](docs/ER_Diagram.png)

## 4. Project Structure

| Directory | Description |
|---|---|
| data/ | Reference CSV files and route data |
| ingest/ | Python ingestion programs |
| simulator/ | Bus simulator |
| sql/ddl/ | Database schemas, tables, and constraints |
| sql/transform/ | Data cleaning and transformation |
| sql/analytics/ | SQL analytics and performance testing |
| docs/ | Diagrams, reports, and benchmark results |
| tools/ | Stream testing utilities |

## 5. Start the Environment

Open PowerShell in the project directory.

```powershell
docker compose up -d --build
```

Check the services:

```powershell
docker compose ps
```

Check the local simulator:

```powershell
curl.exe http://localhost:8081/status
```

Connect to PostgreSQL:

```powershell
docker compose exec db psql -U student -d transit
```

## 6. Python Environment

Create a virtual environment:

```powershell
python -m venv .venv
```

Install dependencies:

```powershell
.\.venv\Scripts\python.exe -m pip install -r ingest\requirements.txt
```

## 7. SQL Execution

SQL files can be executed from the project root using PowerShell:

```powershell
function Run-SQL($file) {
    Get-Content $file -Raw -Encoding UTF8 |
    docker compose exec -T db psql -U student -d transit -v ON_ERROR_STOP=1

    if ($LASTEXITCODE -ne 0) {
        throw "SQL execution failed: $file"
    }
}
```

### Milestone 1 – Data Ingestion

Prepare the raw and reference tables:

```powershell
Run-SQL sql\ddl\01_raw.sql
Run-SQL sql\ddl\02_reference.sql
Run-SQL sql\transform\01_geometry.sql
Run-SQL sql\ddl\03_bus_plan.sql
```

Load the reference CSV data from the container's `/data` directory using the original reference-loading procedure.

Load bus-to-plan assignments while the simulator is available:

```powershell
.\.venv\Scripts\python.exe ingest\load_bus_plan.py
```

Prepare simulation-run tracking:

```powershell
Run-SQL sql\ddl\04_sim_run.sql
Run-SQL sql\transform\02_fix_run.sql
Run-SQL sql\ddl\05_run_constraint.sql
```

Start the Python ingester:

```powershell
.\.venv\Scripts\python.exe ingest\ingester.py
```

The ingester collects GPS messages, inserts micro-batches, records simulator status, maintains load-audit information, and reconnects automatically after interruptions.

After ingestion is complete, stop the ingester before running the offline transformations.

### Milestone 2 – Relational Model and Data Quality

Execute the following files in order:

```powershell
Run-SQL sql\ddl\06_normalized_schema.sql
Run-SQL sql\transform\03_load_normalized.sql
Run-SQL sql\ddl\07_bus_plan_normalized.sql
Run-SQL sql\transform\04_load_bus_plan.sql
Run-SQL sql\ddl\08_zone.sql
Run-SQL sql\transform\05_load_zones.sql
Run-SQL sql\ddl\09_update_bus_plan.sql
Run-SQL sql\ddl\10_data_quality.sql
Run-SQL sql\transform\06_data_quality.sql
Run-SQL sql\transform\07_load_silver.sql
Run-SQL sql\analytics\01_dq_summary.sql
Run-SQL sql\analytics\02_dq_report.sql
```

### Milestone 3 – Trajectories and Zone Events

```powershell
Run-SQL sql\transform\08_trajectories.sql
Run-SQL sql\analytics\03_trajectory_stats.sql
Run-SQL sql\transform\09_zone_events.sql
Run-SQL sql\analytics\04_zone_report.sql
```

### Milestone 4 – Analytics and Performance

```powershell
Run-SQL sql\analytics\05_bus_speed.sql
Run-SQL sql\analytics\06_slowest_plans.sql
Run-SQL sql\analytics\07_index_benchmark.sql
```

The benchmark temporarily removes constraint indexes inside a transaction and restores them using ROLLBACK.

For each benchmark condition, execute one warm-up run followed by five measured runs and calculate the median execution time.

The numbered SQL scripts are intended for staged initialization. They should not all be rerun blindly against an already populated database.

## 8. Local Experimental Results

| Metric | Result |
|---|---:|
| Reference buses | 2,090 |
| Transport plans | 57 |
| Raw GPS records | 369,836 |
| Clean GPS records | 369,836 |
| Rejected records | 0 |
| Bus trajectories | 6,021 |
| Role-based zone events | 33,070 |
| Unique geographic zones | 36 |
| Plan-zone associations | 284 |

## 9. Index Performance

| Query | Before (ms) | After (ms) | Improvement |
|---|---:|---:|---:|
| Bus Query – B-tree | 13.270 | 0.109 | 99.18% |
| Spatial Query – GiST | 172.824 | 16.116 | 90.67% |
| Speed Query – B-tree | 41.716 | 42.304 | -1.41% |

The speed index did not improve performance because approximately 95.25% of the records satisfied the speed filter.

## 10. Reports

All experimental results are available in the `docs/` directory.

| File | Description |
|---|---|
| [ER Diagram](docs/ER_Diagram.png) | Relational database model |
| [Architecture Diagram](docs/Architecture_Diagram.png) | System architecture |
| [Row Count Report](docs/row_count_report.csv) | Database record counts |
| [Data Quality Report](docs/data_quality_report.csv) | Data validation results |
| [Trajectory Report](docs/trajectory_report.csv) | Bus movement trajectories |
| [Zone Events Report](docs/zone_events_report.csv) | Geographic zone events |
| [Bus Speed Report](docs/bus_speed_report.csv) | Individual bus speeds |
| [Plan Speed Report](docs/plan_speed_report.csv) | Transportation plan speeds |
| [Slowest Plans Report](docs/slowest_plans_report.csv) | Slowest transportation plans |
| [Index Performance Report](docs/index_performance_report.csv) | Index performance comparison |
| [Benchmark Trials](docs/index_benchmark_trials.csv) | Individual benchmark measurements |
| [Final Project Report](docs/report.pdf) | Complete project report |

## 11. Limitations

The reported results were collected using the local simulator. Full ingestion and fault-validation testing against the instructor's shared simulator have not yet been confirmed.

Run 3 was interrupted during reconnection testing. The analytics include this partial run.

One transport plan has missing entrance geometry. All 57 plans share their respective departure and return parking zones, so parking events must not be double-counted when interpreting physical visits.

The additional 30-meter zone buffer described in the assignment requires further validation.

## 12. Stop the Project

To stop the containers while preserving the database:

```powershell
docker compose stop
```

To resume database analysis:

```powershell
docker compose start db
```

**Warning:** Do not use `docker compose down -v` unless you intentionally want to delete the stored database volume.