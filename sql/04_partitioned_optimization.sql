-- ============================================================================
-- Project 10: Austin Bike Trips Analysis & Query Cost Reduction
-- Member: Chouaib (Phase 3) — Partitioning Engineer (Option 1 Sandbox-Ready)
-- Verified & documented during Phase 4 QA by Abdollah
-- File: sql/04_partitioned_optimization.sql
-- ============================================================================
-- TECHNICAL NOTE — WHY OPTION 1 (RANGE_BUCKET) IS USED IN BIGQUERY SANDBOX:
--   1. Initial attempt with `PARTITION BY DATE(start_time)` on all ~13 years
--      (2013-12-12 to 2026-08-31) hit two real Google BigQuery Sandbox limits:
--      a) Per-query partition cap:
--         "Too many partitions produced by query, allowed 4000, query produces
--          at least 4540 partitions" (proof: assets/sandbox_limit_4000_partitions.png)
--      b) Mandatory 60-day time-partition expiration in BigQuery Sandbox:
--         Even after loading in 2 batches (< 2020 and >= 2020) to produce 4,540
--         daily partitions, BigQuery Sandbox enforces partition expiration at
--         DATE(start_time) + 60 days without a linked billing account. Because
--         historical trips (2013-2026) are older than 60 days as of Dec 2026,
--         all time partitions expired immediately to 0 rows / 0 logical bytes
--         (proof: assets/sandbox_limit_60day_expiration.png).
--   2. Option 1 Solution (100% Sandbox-compatible, no credit card required):
--      Use `PARTITION BY RANGE_BUCKET(trip_year, GENERATE_ARRAY(2013, 2028, 1))`
--      with `trip_year = EXTRACT(YEAR FROM start_time)`. Integer-range
--      partitions do NOT expire per partition in Sandbox, retain all
--      2,916,659 rows, and trigger identical Partition Pruning on `WHERE trip_year = 2022`.
--      (Note: screenshots were captured on the identical `_bench` validation pair
--       during Phase 4 QA so existing teammate tables were never overwritten.)
-- ============================================================================


-- ----------------------------------------------------------------------------
-- STEP 0 (Reference): Initial standard DDL that would apply WITH billing
-- (Not usable directly on historical data in BigQuery Sandbox without billing)
-- ----------------------------------------------------------------------------
-- CREATE OR REPLACE TABLE `austin-bike-project-516320.austin_bike_lab.trips_partitioned`
-- PARTITION BY DATE(start_time)
-- OPTIONS (partition_expiration_days = NULL) AS
-- SELECT *
-- FROM `bigquery-public-data.austin_bikeshare.bikeshare_trips`;


-- ----------------------------------------------------------------------------
-- STEP 1A: Option 1 Fair Baseline Table (Unpartitioned, identical schema)
-- Creates/refreshes `trips_unpartitioned` with `trip_year` column included.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TABLE `austin-bike-project-516320.austin_bike_lab.trips_unpartitioned` AS
SELECT
  *,
  EXTRACT(YEAR FROM start_time) AS trip_year
FROM `bigquery-public-data.austin_bikeshare.bikeshare_trips`;


-- ----------------------------------------------------------------------------
-- STEP 1B: Option 1 Partitioned Table (Sandbox-compatible, 14 yearly buckets)
-- Creates `trips_partitioned` partitioned by `trip_year` (2013..2027).
-- Verified details: 2,916,659 rows | 339.51 Mo logical bytes.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TABLE `austin-bike-project-516320.austin_bike_lab.trips_partitioned`
PARTITION BY RANGE_BUCKET(trip_year, GENERATE_ARRAY(2013, 2028, 1)) AS
SELECT
  *,
  EXTRACT(YEAR FROM start_time) AS trip_year
FROM `bigquery-public-data.austin_bikeshare.bikeshare_trips`;


-- ----------------------------------------------------------------------------
-- STEP 2A: Baseline Query on Unpartitioned Table (Cache OFF)
-- Run ONLY this block with Query settings -> UNCHECK "Use cached results".
-- ----------------------------------------------------------------------------
WITH hourly_trips AS (
  SELECT
    EXTRACT(HOUR FROM start_time) AS hour_day,
    COUNT(trip_id) AS total_trips,
    ROUND(AVG(duration_minutes), 2) AS avg_duration_min,
    ROUND(APPROX_QUANTILES(duration_minutes, 100)[OFFSET(50)], 2) AS median_duration_mins
  FROM `austin-bike-project-516320.austin_bike_lab.trips_unpartitioned`
  WHERE trip_year = 2022
  GROUP BY hour_day
)
SELECT
  hour_day,
  FORMAT('%02d:00=>%02d:59', hour_day, hour_day) AS time_range,
  total_trips,
  ROUND(SAFE_DIVIDE(total_trips * 100, SUM(total_trips) OVER()), 2) AS percentage_of_trips,
  avg_duration_min,
  median_duration_mins,
  RANK() OVER (ORDER BY total_trips DESC) AS demand_rank
FROM hourly_trips
ORDER BY hour_day ASC;


-- ----------------------------------------------------------------------------
-- STEP 2B: Exact Same Analytical Query on Partitioned Table (Cache OFF)
-- Run ONLY this block with Query settings -> UNCHECK "Use cached results".
-- Triggers Partition Pruning on bucket `trip_year = 2022`.
-- ----------------------------------------------------------------------------
WITH hourly_trips AS (
  SELECT
    EXTRACT(HOUR FROM start_time) AS hour_day,
    COUNT(trip_id) AS total_trips,
    ROUND(AVG(duration_minutes), 2) AS avg_duration_min,
    ROUND(APPROX_QUANTILES(duration_minutes, 100)[OFFSET(50)], 2) AS median_duration_mins
  FROM `austin-bike-project-516320.austin_bike_lab.trips_partitioned`
  WHERE trip_year = 2022
  GROUP BY hour_day
)
SELECT
  hour_day,
  FORMAT('%02d:00=>%02d:59', hour_day, hour_day) AS time_range,
  total_trips,
  ROUND(SAFE_DIVIDE(total_trips * 100, SUM(total_trips) OVER()), 2) AS percentage_of_trips,
  avg_duration_min,
  median_duration_mins,
  RANK() OVER (ORDER BY total_trips DESC) AS demand_rank
FROM hourly_trips
ORDER BY hour_day ASC;


-- ============================================================================
-- STEP 3: Verified Benchmark Results (Year 2022, Cache Disabled)
-- ============================================================================
-- Query caching           : Disabled ("Use cached results" unchecked)
-- Rows returned           : 24 hourly rows (identical output; peak 17h = 25,757 trips / 8.13%)
--
-- [BEFORE — Unpartitioned Table] (assets/baseline_job_metrics.jpg)
--   Bytes processed       : 94.80 Mo
--   Bytes billed          : 95 Mo
--   Rows read (S00 Input) : 2,916,659
--   Execution duration    : 707 ms
--   Slot time             : 8,296 ms
--
-- [AFTER — Partitioned Table] (assets/partitioned_job_metrics.jpg & partitioned_execution_graph.jpg)
--   Bytes processed       : 10.28 Mo   (-89.16% | 9.22x less data scanned)
--   Bytes billed          : 11 Mo      (-88.42% | 8.64x lower billing)
--   Rows read (S00 Input) : 316.98k    (-89.13% | Partition Pruning proof)
--   Execution duration    : 495 ms     (-29.99%)
--   Slot time             : 6,096 ms   (-26.52%)
-- ============================================================================
