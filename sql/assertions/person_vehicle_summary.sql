-- assertions/person_vehicle_summary.sql
-- Each SELECT returns (check_name, passed). passed must be TRUE.

SELECT 'person_summary_total_matches_stg_person' AS check_name,
       (SELECT SUM(persons_listed) FROM `road-crash-pipeline.crash_clean.crash`)
     = (SELECT COUNT(*) FROM `road-crash-pipeline.crash_staging.stg_person`) AS passed

UNION ALL

SELECT 'vehicle_summary_total_matches_stg_vehicle',
       (SELECT SUM(vehicles_listed) FROM `road-crash-pipeline.crash_clean.crash`)
     = (SELECT COUNT(*) FROM `road-crash-pipeline.crash_staging.stg_vehicle`)

UNION ALL

-- Allow up to 0.1% of crashes to differ (10 known crashes differ in the source data).
SELECT 'listed_counts_close_to_claimed_counts',
       SAFE_DIVIDE(
         COUNTIF(persons_listed != no_persons OR vehicles_listed != no_of_vehicles),
         COUNT(*)) <= 0.001
FROM `road-crash-pipeline.crash_clean.crash`;