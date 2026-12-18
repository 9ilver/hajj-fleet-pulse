# Hajj Fleet Pulse | Data quality
**Local runs 2, 3, 6 and 92 · CEN2901**

| Run | Raw GPS reports | Accepted | Distinct rejected |
|---|---:|---:|---:|
| 2 | 153,802 | 153,802 | 0 |
| 3 (interrupted) | 62,074 | 62,074 | 0 |
| 6 | 153,960 | 153,960 | 0 |
| 92 (fault test) | 153,739 | 148,874 | 4,865 |
| **All** | **523,575** | **518,710** | **4,865** |

## Findings
The pipeline accepted 99.07% of reports. The 4,865 rejected reports have 6,743 reason entries because a report may fail multiple checks. The denominator counts GPS reports, not vehicles. Raw payloads remain available for review. The hourly view groups reasons by ingestion time.

The load audit matched all 523,575 stored reports. Every stored report belonged to exactly one of the accepted or rejected sets. This checks classification coverage, not completeness of the incoming stream.

The 174 unknown-ID injections plus two duplicate emissions matched 176 rejected messages by emitted ID, device timestamp and multiplicity. The spherical distance check selected the same 601 jump IDs as the original geography calculation. These checks do not establish detection accuracy for every fault. For example, the simulator logged 316 GPS jumps. A displaced point can trigger two consecutive segment flags. A record-level comparison is needed to identify false positives.

[Counts by rule](data_quality_report.csv)

## Rules and limitations
Checks cover missing fields, invalid or zero coordinates, duplicates, repeated device timestamps, unknown IDs, invalid speed or heading, late arrival, clock skew, out-of-order reports and implausible jumps. The local rules use 30 seconds for lateness and 150 km/h for implied speed. The speed threshold allows substantial headroom above usual bus speeds to reduce sensitivity to small GPS errors. It is a heuristic.

Clock skew requires at least ten observations, with at least 80% deviating from the nominal 500 ms delay by 60 seconds or more. The late rule skips bus–run pairs flagged for skew. Short tracks and combined faults can therefore be missed. A single bad location may also affect the next segment. Compare predicted labels with injected faults before interpreting accuracy.
