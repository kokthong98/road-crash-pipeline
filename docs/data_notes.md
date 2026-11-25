accident: one row = one crash (~202k). Key: ACCIDENT_NO.
person: one row = one person. Key: ACCIDENT_NO + PERSON_ID. Many per crash.
vehicle: one row = one vehicle. Key: ACCIDENT_NO + VEHICLE_ID. Many per crash.
accident_event: one row = one event in a crash (sequence EVENT_SEQ_NO). 1 to 10+ per crash.
road_surface_cond: one row = one surface condition. ~1 per crash, ~1,070 crashes have 2.
atmospheric_cond: one row = one weather condition. ~1 per crash, ~2,500 crashes have 2+.
node: one row = one crash location. ~2 rows per crash (exact copies). 1,294 crashes have no node row.
Rule: reduce every table to 1 row per crash before joining, or counts get inflated.

vehicle.csv: line 366818 (ACCIDENT_NO T20250032572, vehicle B, a parked trailer) has a malformed
VEHICLE_MODEL value: "\"B\"TRL". The file escapes quotes with a backslash, which BigQuery rejects.
Skipped at load (errors allowed = 1). Raw vehicle has 369,180 of 369,181 rows.
Week 2: handle in the Python load step (fix or quarantine).

node staging: raw node = 407,410 rows for 201,003 crashes (mostly exact copies).
After removing copies, 3,148 crashes still had 2-3 rows differing only in DEG_URBAN_NAME.
stg_node = 1 row per crash. deg_urban_name kept as alphabetically first label;
deg_urban_conflict = TRUE for the 3,148 crashes with more than one label.
1,294 crashes have no node row at all (handled later with LEFT JOIN).
Use lga_name (no conflicts) for the Geelong comparison, not deg_urban_name.


vehicle (finding 1): VEHICLE_YEAR_MANUF has 31,386 zeros and one 3001 (neither is in the data dictionary).
Set to NULL outside 1900-2027. There are also 7,184 blanks, so year_null in stg_vehicle = 38,571.

vehicle (finding 2): TOTAL_NO_OCCUPANTS reaches 96 (trains 96, one tram 53, buses 49), which is plausible.
One car with 20 occupants looks suspicious; kept, not deleted. 74 blanks are valid per the dictionary.

road_surface_cond / atmospheric_cond: ~1,070 and ~2,500 crashes have 2+ conditions; the same pair can appear in
both orders (Dry + Wet / Wet + Dry; Fog + Raining / Raining + Fog), so SEQ does not mean "main condition".
Clean layer: keep SEQ 0 as the main condition, add a "has more than one" flag.

person/vehicle counts vs accident: 10 crashes (of 202,297) disagree.
2 crashes list 1 fewer person than the accident row claims; 3 crashes claim 1 vehicle but have no vehicle rows;
5 recent crashes (T2025...) list 1 more vehicle than claimed. Explains the totals exactly:
persons 472,364 listed vs 472,366 claimed; vehicles 369,181 listed vs 369,179 claimed.
Likely provisional or separately recorded counts. Tests allow a small tolerance (0.1% of crashes) instead of an exact match.

## Crashes with no vehicle rows
10 crashes have no rows in the vehicle table. 7 of them claim 0 vehicles (consistent).
3 claim 1 vehicle but none is listed (T20210022263, T20210022607, T20230009098).
Vehicle flags are NULL (unknown) for all 10.