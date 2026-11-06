-- =====================================================================
-- staging/stg_vehicle.sql
-- =====================================================================
-- WHAT THIS DOES
--   Builds the staging table for vehicles involved in crashes.
--   One row = one vehicle in one crash.
--   Key = accident_no + vehicle_id (a crash can have several vehicles, A, B, C...).
--
-- INPUT   crash_raw.vehicle     (all columns are text, loaded exactly as in the CSV)
-- OUTPUT  crash_staging.stg_vehicle   (typed, tidy names, words for codes, bad values -> NULL)
-- The raw table is never changed. This query can be re-run any time (CREATE OR REPLACE).
--
-- RULES (from the data dictionary and from profiling the data)
--   1. IDs and code columns stay as TEXT (never used for maths; keeps leading zeros like '00').
--   2. Numbers are converted with SAFE_CAST: if a value cannot be converted, we get NULL, not an error.
--   3. VEHICLE_YEAR_MANUF has impossible values (31,386 zeros and one 3001; not in the dictionary).
--      Years outside 1900-2027 become NULL. 2027 is allowed because model years can run ahead.
--   4. LEVEL_OF_DAMAGE codes are translated to words using the dictionary. Any other code = 'Not known'.
--   5. Only the columns needed for the project are kept. Make, model, colour, weight etc. are left out
--      on purpose (they can be added later from the raw table).
--
-- EXPECTED RESULTS (see checks/stg_vehicle_checks.sql)
--   total_rows 369,180 (the raw CSV has 369,181 rows; 1 malformed row was skipped at load:
--                       ACCIDENT_NO T20250032572, vehicle B)
--   distinct_keys 369,180      -> every vehicle row is unique
--   year_null 38,571           = 7,184 blank + 31,386 zeros + 1 (the 3001)
--   damage_not_known 27,233    occupants_null 74 (blank in the source; allowed by the dictionary)
-- =====================================================================

CREATE OR REPLACE TABLE `road-crash-pipeline.crash_staging.stg_vehicle` AS
SELECT
  -- Keys: text, only renamed to lower case.
  ACCIDENT_NO                              AS accident_no,
  VEHICLE_ID                               AS vehicle_id,

  -- Vehicle type: the raw file already has both the code and the words, so just rename.
  VEHICLE_TYPE                             AS vehicle_type_code,
  VEHICLE_TYPE_DESC                        AS vehicle_type_desc,

  -- Year of manufacture, in two steps:
  --   SAFE_CAST(... AS INT64)  text -> whole number (NULL if it cannot be converted, e.g. blank)
  --   CASE WHEN ... BETWEEN    keep it only if it is a believable year.
  -- A CASE with no ELSE returns NULL, so 0 and 3001 become NULL here.
  CASE WHEN SAFE_CAST(VEHICLE_YEAR_MANUF AS INT64) BETWEEN 1900 AND 2027
       THEN SAFE_CAST(VEHICLE_YEAR_MANUF AS INT64)
  END                                      AS vehicle_year_manuf,

  -- Occupants: text -> number. Blanks stay NULL (the dictionary says NULL is valid here).
  -- Values up to 96 are real (trains 96, tram 53, buses 49), so no upper limit is applied.
  SAFE_CAST(TOTAL_NO_OCCUPANTS AS INT64)   AS total_no_occupants,

  -- Level of damage: keep the original code, and add the words from the data dictionary.
  LEVEL_OF_DAMAGE                          AS level_of_damage_code,
  CASE LEVEL_OF_DAMAGE                     -- reads: "look at the code, and pick the matching words"
    WHEN '1' THEN 'Minor'
    WHEN '2' THEN 'Moderate (driveable vehicle)'
    WHEN '3' THEN 'Moderate (unit towed away)'
    WHEN '4' THEN 'Major (unit towed away)'
    WHEN '5' THEN 'Extensive (unrepairable)'
    WHEN '6' THEN 'Nil damage'
    ELSE 'Not known'                       -- code 9 and anything unexpected
  END                                      AS level_of_damage_desc,

  -- Traffic control: the raw file has code and words. Code stays text, so '00' keeps its zero.
  -- '99' = Unknown (about 4% of vehicles) is kept as its own label, so counts still add up.
  TRAFFIC_CONTROL                          AS traffic_control_code,
  TRAFFIC_CONTROL_DESC                     AS traffic_control_desc,

  -- Road surface type: code and words already in the raw file (1 paved, 2 unpaved, 3 gravel, 9 not known).
  ROAD_SURFACE_TYPE                        AS road_surface_type_code,
  ROAD_SURFACE_TYPE_DESC                   AS road_surface_type_desc

FROM `road-crash-pipeline.crash_raw.vehicle`;
