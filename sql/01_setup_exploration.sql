-- ============================================================================
-- Project 10: Austin Bike Trips Analysis & Query Cost Reduction
-- Member: Salah Malih — Phase 1: Cloud Setup & Data Explorer
-- File: sql/01_setup_exploration.sql
-- Platform: Google Cloud BigQuery Sandbox
-- Public table: bigquery-public-data.austin_bikeshare.bikeshare_trips
-- ============================================================================
-- IMPORTANT: the project name contains hyphens, so the full table name must
-- always be wrapped in backticks: `bigquery-public-data...`
-- ============================================================================


-- ----------------------------------------------------------------------------
-- STEP 0: Create the team dataset in our own project (run once)
-- Location: US (same location as the public dataset, required for queries
-- that mix our tables with the public table).
-- ----------------------------------------------------------------------------
CREATE SCHEMA IF NOT EXISTS austin_bike_lab
OPTIONS (
  location = 'US',
  description = 'Project 10 - Austin Bikeshare analysis and query cost reduction'
);


-- ----------------------------------------------------------------------------
-- STEP 1: Inspect the schema (column names and data types)
-- Verified result (screenshot: assets/phase1_schema.png):
--   trip_id STRING, subscriber_type STRING, bike_id STRING,
--   bike_type STRING, start_time TIMESTAMP, start_station_id INT64,
--   start_station_name STRING, end_station_id STRING,
--   end_station_name STRING, duration_minutes (see full output)
-- NOTE: start_station_id is INT64 but end_station_id is STRING.
--       Comparing/joining them needs CAST(end_station_id AS INT64)
--       or CAST(start_station_id AS STRING).
-- ----------------------------------------------------------------------------
SELECT
  column_name,
  data_type,
  is_nullable
FROM
  `bigquery-public-data.austin_bikeshare.INFORMATION_SCHEMA.COLUMNS`
WHERE
  table_name = 'bikeshare_trips'
ORDER BY
  ordinal_position;


-- ----------------------------------------------------------------------------
-- STEP 2: Volume and missing values on the key columns
-- Verified result (screenshot: assets/phase1_missing_values.jpg):
--   total_rows            = 2,916,659
--   missing_start_station =     4,447  (0.15%)
--   missing_end_station   =    31,788  (1.09%)
--   missing_start_time    =         0
-- => start_time is complete, so DATE(start_time) is a safe partition key.
--    Station columns are NOT complete: station-level analysis must filter
--    or handle NULL station ids/names.
-- ----------------------------------------------------------------------------
SELECT
  COUNT(*) AS total_rows,
  COUNTIF(start_station_id IS NULL) AS missing_start_station,
  COUNTIF(end_station_id IS NULL) AS missing_end_station,
  COUNTIF(start_time IS NULL) AS missing_start_time,
  ROUND(COUNTIF(start_station_id IS NULL) * 100 / COUNT(*), 2)
    AS pct_missing_start_station,
  ROUND(COUNTIF(end_station_id IS NULL) * 100 / COUNT(*), 2)
    AS pct_missing_end_station
FROM
  `bigquery-public-data.austin_bikeshare.bikeshare_trips`;


-- ----------------------------------------------------------------------------
-- STEP 3: Available date range
-- Verified result (screenshot: assets/phase1_date_range.png):
--   first_trip = 2013-12-12 16:48:46 UTC
--   last_trip  = 2026-08-31 23:52:00 UTC
-- NOTE: coverage spans almost 13 years, so date filters for benchmarking
-- should use a closed period (e.g. year 2022, as in
-- sql/03_baseline_unpartitioned.sql) to stay reproducible.
-- ----------------------------------------------------------------------------
SELECT
  MIN(start_time) AS first_trip,
  MAX(start_time) AS last_trip,
  DATE_DIFF(DATE(MAX(start_time)), DATE(MIN(start_time)), DAY)
    AS total_days_covered
FROM
  `bigquery-public-data.austin_bikeshare.bikeshare_trips`;


-- ----------------------------------------------------------------------------
-- STEP 4: Missing values on ALL columns + duration sanity check
-- (completes Step 2; run and paste the result into the Phase 1 report)
-- ----------------------------------------------------------------------------
SELECT
  COUNT(*) AS total_rows,
  COUNTIF(trip_id IS NULL) AS missing_trip_id,
  COUNTIF(subscriber_type IS NULL) AS missing_subscriber_type,
  COUNTIF(bike_id IS NULL) AS missing_bike_id,
  COUNTIF(bike_type IS NULL) AS missing_bike_type,
  COUNTIF(start_station_name IS NULL) AS missing_start_station_name,
  COUNTIF(end_station_name IS NULL) AS missing_end_station_name,
  COUNTIF(duration_minutes IS NULL) AS missing_duration,
  COUNTIF(duration_minutes <= 0) AS invalid_duration,
  MIN(duration_minutes) AS min_duration_minutes,
  MAX(duration_minutes) AS max_duration_minutes,
  ROUND(AVG(duration_minutes), 2) AS avg_duration_minutes
FROM
  `bigquery-public-data.austin_bikeshare.bikeshare_trips`;


-- ----------------------------------------------------------------------------
-- STEP 5: Distinct values overview (categories and stations)
-- ----------------------------------------------------------------------------
SELECT
  COUNT(DISTINCT subscriber_type) AS subscriber_types,
  COUNT(DISTINCT bike_type) AS bike_types,
  COUNT(DISTINCT bike_id) AS distinct_bikes,
  COUNT(DISTINCT start_station_id) AS distinct_start_stations,
  COUNT(DISTINCT end_station_id) AS distinct_end_stations
FROM
  `bigquery-public-data.austin_bikeshare.bikeshare_trips`;


-- ----------------------------------------------------------------------------
-- STEP 6: Trips per year (checks coverage and growth before benchmarking)
-- ----------------------------------------------------------------------------
SELECT
  EXTRACT(YEAR FROM start_time) AS trip_year,
  COUNT(*) AS total_trips
FROM
  `bigquery-public-data.austin_bikeshare.bikeshare_trips`
GROUP BY
  trip_year
ORDER BY
  trip_year;


-- ----------------------------------------------------------------------------
-- STEP 7: Table size metadata
-- INFORMATION_SCHEMA.TABLE_STORAGE needs permissions on the public project
-- and may return no rows in the Sandbox; in that case read the size from
-- the table "Details" tab in the BigQuery console and note it in the
-- Phase 1 report (docs/phase1_salah_exploration.md).
-- ----------------------------------------------------------------------------
SELECT
  table_name,
  total_rows,
  total_logical_bytes,
  ROUND(total_logical_bytes / POW(1024, 2), 2) AS size_mb,
  ROUND(total_logical_bytes / POW(1024, 3), 3) AS size_gb
FROM
  `bigquery-public-data.austin_bikeshare.INFORMATION_SCHEMA.TABLE_STORAGE`
WHERE
  table_name = 'bikeshare_trips';
