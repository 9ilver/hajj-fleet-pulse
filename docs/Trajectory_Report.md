# Hajj Fleet Pulse | Trajectories and visits

The four local runs contributed 518,710 accepted positions and 8,060 bus–run trajectories. Runs 2, 3, 6 and 92 contributed 2,044, 1,933, 2,044 and 2,039 trajectories respectively. Run 3 is partial.

MobilityDB orders points by simulated time and breaks sequences at gaps longer than five minutes to avoid interpolating long periods of missing data. The pipeline projects trajectories into EPSG:32637. It intersects each trajectory with the assigned zones buffered by 30 m and measures continuous intervals of presence.

| Role | Events |
|---|---:|
| Pickup | 10,007 |
| Entrance | 11,237 |
| Drop-off | 10,773 |
| Departure parking | 11,407 |
| Return parking | 11,407 |
| **Role events** | **54,831** |

The two parking roles share geometry within each plan. Include just one in physical parking summaries. Time in a zone may include movement. One plan lacks entrance geometry.

Source: [Final plan analysis](final_plan_analysis.csv), grouped by role across 57 plans.
