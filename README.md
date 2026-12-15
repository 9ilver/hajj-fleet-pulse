# \# Hajj Fleet Pulse

# 

# \*\*Umm Al-Qura University\*\*  

# \*\*Course:\*\* CEN2901 – Data Engineering  

## Team Members

| Student Name | Student ID |
|---|---|
| Anas Abdullah Afif | 445003205 |
| Abdulrahman Talal Alqurashi | 445003089 |
| Mohmad Abdulrahman Alghamdi | 445001675 |
| Albaraa Adulqader Alsaedi | 443002385 |
# 

# \## 1. Project Overview

# 

# Hajj Fleet Pulse is a data engineering pipeline designed to collect, validate, transform, and analyze GPS data from buses operating during Hajj.

# 

# The project uses Python, PostgreSQL, PostGIS, MobilityDB, Docker, and SQL to analyze bus trajectories, zone visits, transportation plans, and database query performance.

# 

# \## 2. Requirements

# 

# \- Docker Desktop with Docker Compose

# \- Python 3.11 or newer

# \- At least 4 GB of memory allocated to Docker

# \- Windows PowerShell or an equivalent terminal

# \- PostgreSQL with PostGIS and MobilityDB

# 

# \## 3. System Architecture

# 

# Bus Simulator → Python Ingester → Raw Layer → Data Quality Validation → Silver Layer → MobilityDB Trajectories → Analytics and Reports

# 

# The architecture diagram is available in `docs/Architecture\_Diagram.png`.

# 

# The relational database diagram is available in `docs/ER\_Diagram.png`.

# 

# \## 4. Project Structure

# 

# | Directory | Description |

# |---|---|

# | data/ | Reference CSV files and route data |

# | ingest/ | Python ingestion programs |

# | simulator/ | Bus simulator |

# | sql/ddl/ | Database schemas, tables, and constraints |

# | sql/transform/ | Data cleaning and transformation |

# | sql/analytics/ | SQL analytics and performance testing |

# | docs/ | Diagrams, reports, and benchmark results |

# | tools/ | Stream testing utilities |

# 

# \## 5. Start the Environment

# 

# Open PowerShell in the project directory.

# 

# ```powershell

# docker compose up -d --build

# ```

# 

# Check the services:

# 

# ```powershell

# docker compose ps

# ```

# 

# Check the local simulator:

# 

# ```powershell

# curl.exe http://localhost:8081/status

# ```

# 

# Connect to PostgreSQL:

# 

# ```powershell

# docker compose exec db psql -U student -d transit

# ```

# 

# \## 6. Python Environment

# 

# Create a virtual environment:

# 

# ```powershell

# python -m venv .venv

# ```

# 

# Install dependencies:

# 

# ```powershell

# .\\.venv\\Scripts\\python.exe -m pip install -r ingest\\requirements.txt

# ```

# 

# \## 7. SQL Execution

# 

# SQL files can be executed from the project root using PowerShell:

# 

# ```powershell

# function Run-SQL($file) {

# &#x20;   Get-Content $file -Raw -Encoding UTF8 |

# &#x20;   docker compose exec -T db psql -U student -d transit -v ON\_ERROR\_STOP=1

# 

# &#x20;   if ($LASTEXITCODE -ne 0) {

# &#x20;       throw "SQL execution failed: $file"

# &#x20;   }

# }

# ```

# 

# \### Milestone 1 – Data Ingestion

# 

# Prepare the raw and reference tables:

# 

# ```powershell

# Run-SQL sql\\ddl\\01\_raw.sql

# Run-SQL sql\\ddl\\02\_reference.sql

# Run-SQL sql\\transform\\01\_geometry.sql

# Run-SQL sql\\ddl\\03\_bus\_plan.sql

# ```

# 

# Load the reference CSV data from the container's `/data` directory using the original reference-loading procedure.

# 

# Load bus-to-plan assignments while the simulator is available:

# 

# ```powershell

# .\\.venv\\Scripts\\python.exe ingest\\load\_bus\_plan.py

# ```

# 

# Prepare simulation-run tracking:

# 

# ```powershell

# Run-SQL sql\\ddl\\04\_sim\_run.sql

# Run-SQL sql\\transform\\02\_fix\_run.sql

# Run-SQL sql\\ddl\\05\_run\_constraint.sql

# ```

# 

# Start the Python ingester:

# 

# ```powershell

# .\\.venv\\Scripts\\python.exe ingest\\ingester.py

# ```

# 

# The ingester collects GPS messages, inserts micro-batches, records simulator status, maintains load-audit information, and reconnects automatically after interruptions.

# 

# After ingestion is complete, stop the ingester before running the offline transformations.

# 

# \### Milestone 2 – Relational Model and Data Quality

# 

# Execute the following files in order:

# 

# ```powershell

# Run-SQL sql\\ddl\\06\_normalized\_schema.sql

# Run-SQL sql\\transform\\03\_load\_normalized.sql

# Run-SQL sql\\ddl\\07\_bus\_plan\_normalized.sql

# Run-SQL sql\\transform\\04\_load\_bus\_plan.sql

# Run-SQL sql\\ddl\\08\_zone.sql

# Run-SQL sql\\transform\\05\_load\_zones.sql

# Run-SQL sql\\ddl\\09\_update\_bus\_plan.sql

# Run-SQL sql\\ddl\\10\_data\_quality.sql

# Run-SQL sql\\transform\\06\_data\_quality.sql

# Run-SQL sql\\transform\\07\_load\_silver.sql

# Run-SQL sql\\analytics\\01\_dq\_summary.sql

# Run-SQL sql\\analytics\\02\_dq\_report.sql

# ```

# 

# \### Milestone 3 – Trajectories and Zone Events

# 

# ```powershell

# Run-SQL sql\\transform\\08\_trajectories.sql

# Run-SQL sql\\analytics\\03\_trajectory\_stats.sql

# Run-SQL sql\\transform\\09\_zone\_events.sql

# Run-SQL sql\\analytics\\04\_zone\_report.sql

# ```

# 

# \### Milestone 4 – Analytics and Performance

# 

# ```powershell

# Run-SQL sql\\analytics\\05\_bus\_speed.sql

# Run-SQL sql\\analytics\\06\_slowest\_plans.sql

# Run-SQL sql\\analytics\\07\_index\_benchmark.sql

# ```

# 

# The benchmark temporarily removes constraint indexes inside a transaction and restores them using ROLLBACK.

# 

# For each benchmark condition, execute one warm-up run followed by five measured runs and calculate the median execution time.

# 

# The numbered SQL scripts are intended for staged initialization. They should not all be rerun blindly against an already populated database.

# 

# \## 8. Local Experimental Results

# 

# | Metric | Result |

# |---|---:|

# | Reference buses | 2,090 |

# | Transport plans | 57 |

# | Raw GPS records | 369,836 |

# | Clean GPS records | 369,836 |

# | Rejected records | 0 |

# | Bus trajectories | 6,021 |

# | Role-based zone events | 33,070 |

# | Unique geographic zones | 36 |

# | Plan-zone associations | 284 |

# 

# \## 9. Index Performance

# 

# | Query | Before (ms) | After (ms) | Improvement |

# |---|---:|---:|---:|

# | Bus Query – B-tree | 13.270 | 0.109 | 99.18% |

# | Spatial Query – GiST | 172.824 | 16.116 | 90.67% |

# | Speed Query – B-tree | 41.716 | 42.304 | -1.41% |

# 

# The speed index did not improve performance because approximately 95.25% of the records satisfied the speed filter.

# 

# \## 10. Reports

# 

# All experimental results are available in the `docs/` directory, including:

# 

# \- ER\_Diagram.png

# \- Architecture\_Diagram.png

# \- row\_count\_report.csv

# \- data\_quality\_report.csv

# \- trajectory\_report.csv

# \- zone\_events\_report.csv

# \- bus\_speed\_report.csv

# \- plan\_speed\_report.csv

# \- slowest\_plans\_report.csv

# \- index\_performance\_report.csv

# \- index\_benchmark\_trials.csv

# \- report.pdf

# 

# \## 11. Limitations

# 

# The reported results were collected using the local simulator. Full ingestion and fault-validation testing against the instructor's shared simulator have not yet been confirmed.

# 

# Run 3 was interrupted during reconnection testing. The analytics include this partial run.

# 

# One transport plan has missing entrance geometry. All 57 plans share their respective departure and return parking zones, so parking events must not be double-counted when interpreting physical visits.

# 

# The additional 30-meter zone buffer described in the assignment requires further validation.

# 

# \## 12. Stop the Project

# 

# To stop the containers while preserving the database:

# 

# ```powershell

# docker compose stop

# ```

# 

# To resume database analysis:

# 

# ```powershell

# docker compose start db

# ```

# 

# Do not use `docker compose down -v` unless you intentionally want to delete the stored database volume.

