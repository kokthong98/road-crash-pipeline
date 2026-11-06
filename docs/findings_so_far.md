# Findings so far (Victorian road crash pipeline)

Source: Victoria road crash data, Department of Transport and Planning
(opendata.transport.vic.gov.au), licence CC BY 4.0. Covers 2012-01-01 to 2026-02-28.

## Raw tables (loaded as text into crash_raw)
| Table | One row = | Rows |
|---|---|---|
| accident | one crash | 202,297 |
| person | one person (key accident_no + person_id) | 472,364 |
| vehicle | one vehicle (key accident_no + vehicle_id) | 369,180 (1 row skipped at load) |
| node | crash location | 407,410 |
| accident_event | one event in a crash (1 to 10+ per crash) | 332,090 |
| road_surface_cond | road surface condition (~1 per crash) | 203,374 |
| atmospheric_cond | weather condition (~1 per crash) | 204,866 |

## Load issues
- vehicle.csv line 366818 (ACCIDENT_NO T20250032572, vehicle B, a parked trailer) has a malformed VEHICLE_MODEL
  value that breaks BigQuery's CSV parser (backslash-escaped quotes). Skipped at load (errors allowed = 1).
  To handle in the Python load step (fix or quarantine).

## Data quality findings
- node: ~2 rows per crash (mostly exact copies). After removing copies, 3,148 crashes still have 2-3 rows
  that differ only in DEG_URBAN_NAME. stg_node keeps one row per crash and flags the conflicts.
  1,294 crashes have no node row at all (kept via LEFT JOIN).
- Special codes: SPEED_ZONE 777 (other speed limit), 888 (camping grounds, off road), 999 (not known)
  -> numeric speed NULL, meaning kept in a note column (15,169 rows).
- Severity: 1 fatal, 2 serious injury, 3 other injury, 4 non-injury (4 crashes). Worked out from injury counts.
  A handful of crashes disagree with their injury counts.
- person: HELMET_BELT_WORN 9 (not known) is ~28% of people; EJECTED_CODE has a 9 and blanks not in the dictionary;
  ROAD_USER_TYPE codes 2 and 7 are both described as "Drivers" (3 and 8 as "Passengers").
- 2026 is a partial year (228 crashes); recent records are incomplete, so exclude or label it.
- Full years run about 12,000 to 15,800 crashes. 2020 and 2018 are lowest (2020 may be COVID, not confirmed).
- Reconciliation: 3,642 fatalities in person = 3,642 deaths summed in accident.

## Staged so far
stg_node, stg_accident, stg_person, plus lookups ref_light_condition and ref_severity (in crash_staging).
