-- staging/stg_person.sql
-- Staging for people involved in crashes (one row per person; key = accident_no + person_id).
-- IDs stay as text. Code columns keep the original code plus a words column from the data dictionary.
-- "Not known" stays as its own label, so counts add up (belt 130,821; sex 16,979).
-- vehicle_id is NULL for pedestrians (18,926 people).
-- taken_hospital_code and ejected_code stay raw: the data does not match the dictionary for them.

CREATE OR REPLACE TABLE `road-crash-pipeline.crash_staging.stg_person` AS
SELECT
  ACCIDENT_NO                          AS accident_no,
  PERSON_ID                            AS person_id,
  VEHICLE_ID                           AS vehicle_id,
  SEX                                  AS sex_code,
  CASE SEX WHEN 'M' THEN 'Male'
           WHEN 'F' THEN 'Female'
           ELSE 'Not known' END        AS sex_desc,
  AGE_GROUP                            AS age_group,
  SAFE_CAST(INJ_LEVEL AS INT64)        AS inj_level,
  INJ_LEVEL_DESC                       AS inj_level_desc,
  SEATING_POSITION                     AS seating_position,
  HELMET_BELT_WORN                     AS helmet_belt_code,
  CASE HELMET_BELT_WORN
    WHEN '1' THEN 'Seatbelt worn'
    WHEN '2' THEN 'Seatbelt not worn'
    WHEN '3' THEN 'Child restraint worn'
    WHEN '4' THEN 'Child restraint not worn'
    WHEN '5' THEN 'Seatbelt/restraint not fitted'
    WHEN '6' THEN 'Crash helmet worn'
    WHEN '7' THEN 'Crash helmet not worn'
    WHEN '8' THEN 'Not appropriate'
    ELSE 'Not known' END               AS helmet_belt_desc,
  ROAD_USER_TYPE                       AS road_user_type_code,
  ROAD_USER_TYPE_DESC                  AS road_user_type_desc,
  LICENCE_STATE                        AS licence_state,
  TAKEN_HOSPITAL                       AS taken_hospital_code,
  EJECTED_CODE                         AS ejected_code
FROM `road-crash-pipeline.crash_raw.person`;
