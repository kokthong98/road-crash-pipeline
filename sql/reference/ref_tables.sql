-- reference/ref_tables.sql
-- Lookup tables (code -> words). The CSV only has codes, so the words are typed in
-- from the dataset's data dictionary and joined in during staging.
-- Light condition codes come from the data dictionary.
-- Severity meanings were worked out from the data (1 = all crashes with deaths,
-- 2 = serious injury, 3 = other injury, 4 = no injury); confirm against official docs.
-- Note: create the dataset crash_staging first (Region: australia-southeast2).

CREATE OR REPLACE TABLE `road-crash-pipeline.crash_staging.ref_light_condition` AS
SELECT '1' AS light_code, 'Day' AS light_desc
UNION ALL SELECT '2', 'Dusk/dawn'
UNION ALL SELECT '3', 'Dark, street lights on'
UNION ALL SELECT '4', 'Dark, street lights off'
UNION ALL SELECT '5', 'Dark, no street lights'
UNION ALL SELECT '6', 'Dark, street lights unknown'
UNION ALL SELECT '9', 'Unknown';

CREATE OR REPLACE TABLE `road-crash-pipeline.crash_staging.ref_severity` AS
SELECT '1' AS severity_code, 'Fatal' AS severity_desc
UNION ALL SELECT '2', 'Serious injury'
UNION ALL SELECT '3', 'Other injury'
UNION ALL SELECT '4', 'Non-injury';
