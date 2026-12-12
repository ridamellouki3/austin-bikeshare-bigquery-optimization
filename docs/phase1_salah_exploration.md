# Phase 1 — Cloud Setup & Data Exploration (Salah Malih)

**Project 10: Austin Bike Trips Analysis & Query Cost Reduction**
Platform: Google Cloud BigQuery Sandbox
Public table: `bigquery-public-data.austin_bikeshare.bikeshare_trips`
Team dataset: `austin_bike_lab`
SQL script: [`sql/01_setup_exploration.sql`](../sql/01_setup_exploration.sql)

## 1. Setup done

- BigQuery Sandbox project created (no credit card required).
- Team dataset `austin_bike_lab` created for our own tables
  (`trips_unpartitioned`, `trips_partitioned`).
- Team members granted access (BigQuery Data Editor + BigQuery Job User):
  Abdellah, Chouaib, Rida. Salah is Owner.
  Screenshot: [`assets/phase1_team_access.jpg`](../assets/phase1_team_access.jpg)

## 2. Schema (verified)

Screenshot: [`assets/phase1_schema.png`](../assets/phase1_schema.png)

| Column | Type |
|---|---|
| `trip_id` | STRING |
| `subscriber_type` | STRING |
| `bike_id` | STRING |
| `bike_type` | STRING |
| `start_time` | TIMESTAMP |
| `start_station_id` | INT64 |
| `start_station_name` | STRING |
| `end_station_id` | STRING |
| `end_station_name` | STRING |
| `duration_minutes` | numeric (full type in Step 1 output) |

**Watch out:** `start_station_id` is `INT64` but `end_station_id` is
`STRING`. Any comparison or join between them needs a `CAST`.

## 3. Volume and missing values (verified)

Screenshot: [`assets/phase1_missing_values.jpg`](../assets/phase1_missing_values.jpg)

| Metric | Value |
|---|---:|
| Total rows | **2,916,659** |
| Missing `start_station_id` | 4,447 (0.15%) |
| Missing `end_station_id` | 31,788 (1.09%) |
| Missing `start_time` | **0** |

Conclusions:

- `start_time` is complete → `PARTITION BY DATE(start_time)` is a safe
  partitioning key (Phase 3), and hourly analysis (Phase 2) loses no rows.
- Station ids are **not** complete. Station-level analysis must filter
  `WHERE start_station_id IS NOT NULL` (or handle the NULL group), and
  end-station analysis loses about 1.09% of trips.
- Correction to an earlier note: the table does **not** have "0 null
  values" overall — only `start_time` (and duration, per Phase 2 audit)
  are clean.

## 4. Date range (verified)

Screenshot: [`assets/phase1_date_range.png`](../assets/phase1_date_range.png)

- First trip: **2013-12-12 16:48:46 UTC**
- Last trip: **2026-08-31 23:52:00 UTC**
- Coverage: almost 13 years → the before/after benchmark uses a closed
  period (year 2022) so results stay reproducible.

## 5. Handoff to the team

- **Rida (Phase 2):** `start_time` complete, use it for peak hours;
  filter NULL stations only for station-level cuts.
- **Abdo (Phase 3 baseline):** copy the public table into
  `austin_bike_lab.trips_unpartitioned`, cache OFF, record bytes processed.
- **Chouaib (Phase 3 partitioning):** partition by `DATE(start_time)`;
  no NULL partition risk since `start_time` has no missing values.
- **Abdollah (Phase 4):** baseline metadata above (2,916,659 rows,
  2013-12-12 → 2026-08-31) for the final report.

## 6. Table size and metadata (verified, Details tab, 2026-12-12)

Project: `austin-bike-project-516320`

| Metric | Value |
|---|---|
| Table size (total logical bytes) | **317.26 MB** |
| Current physical bytes | 37.95 MB |
| Number of rows | 2,916,659 |
| Data location | US |
| Created | 2023-07-17 |
| Last modified | 2026-12-12 |
| Partitioning / clustering | none |

The public table is not partitioned, which is exactly why Phase 3
(partitioning by `DATE(start_time)`) can cut the bytes scanned on
date-filtered queries.

Team dataset `austin_bike_lab` exists in the project (location US,
created 2026-12-01) and is currently empty — ready for Abdo's
`trips_unpartitioned` and Chouaib's `trips_partitioned`.

**Phase 1 complete:** project + dataset created, team access granted,
schema documented, volume / missing values / date range / table size
verified.
