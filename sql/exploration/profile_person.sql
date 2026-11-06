-- exploration/profile_person.sql
-- One-off profiling: list the values in each code column of raw person and how often each appears,
-- to find special codes before writing staging. Used the data dictionary to decode them.
-- Findings: SEX U = not known; HELMET_BELT_WORN 9 = not known (130,820 rows, ~28%);
-- EJECTED_CODE has a 9 and blanks that are not in the dictionary; ROAD_USER_TYPE codes 2 and 7
-- are both described as "Drivers" (3 and 8 both "Passengers").
-- Note: BigQuery shows 50 rows per page, so check page 2 for the last column.
SELECT 'SEX' AS col, SEX AS value, COUNT(*) AS n
FROM `road-crash-pipeline.crash_raw.person` GROUP BY SEX
UNION ALL SELECT 'AGE_GROUP', AGE_GROUP, COUNT(*)
FROM `road-crash-pipeline.crash_raw.person` GROUP BY AGE_GROUP
UNION ALL SELECT 'INJ_LEVEL', CONCAT(INJ_LEVEL, ' = ', INJ_LEVEL_DESC), COUNT(*)
FROM `road-crash-pipeline.crash_raw.person` GROUP BY INJ_LEVEL, INJ_LEVEL_DESC
UNION ALL SELECT 'HELMET_BELT_WORN', HELMET_BELT_WORN, COUNT(*)
FROM `road-crash-pipeline.crash_raw.person` GROUP BY HELMET_BELT_WORN
UNION ALL SELECT 'ROAD_USER_TYPE', CONCAT(ROAD_USER_TYPE, ' = ', ROAD_USER_TYPE_DESC), COUNT(*)
FROM `road-crash-pipeline.crash_raw.person` GROUP BY ROAD_USER_TYPE, ROAD_USER_TYPE_DESC
UNION ALL SELECT 'TAKEN_HOSPITAL', TAKEN_HOSPITAL, COUNT(*)
FROM `road-crash-pipeline.crash_raw.person` GROUP BY TAKEN_HOSPITAL
UNION ALL SELECT 'EJECTED_CODE', EJECTED_CODE, COUNT(*)
FROM `road-crash-pipeline.crash_raw.person` GROUP BY EJECTED_CODE
ORDER BY col, n DESC;
