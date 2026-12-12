# Projet 10 : Analyser les trajets à vélo et réduire le coût des requêtes

**Plateforme :** Google Cloud · BigQuery Sandbox  
**Dataset Public :** `bigquery-public-data.austin_bikeshare.bikeshare_trips`  
**Volume vérifié :** `2 916 659` trajets (0 `start_time` nul ; `start_station_id` nul : 4 447, `end_station_id` nul : 31 788 — voir `docs/phase1_salah_exploration.md`)

---

## Objectif du Projet
À partir des données publiques d’Austin Bikeshare dans **Google Cloud BigQuery**, ce projet consiste à :
1. **Analyser la demande horaire** afin d'identifier les **heures de pointe** (*peak hours*), les durées typiques (moyenne vs. médiane) et les comportements **Semaine vs. Week-end**.
2. **Optimiser l'architecture de stockage** via le **partitionnement par date** (`PARTITION BY DATE(start_time)`).
3. **Comparer le volume lu** (*Bytes processed*) et le coût estimé de la **même requête analytique** avant et après partitionnement.

---

## Répartition des Tâches (Équipe de 5)

| Phase | Membre | Rôle | Livrables Clés |
| :--- | :--- | :--- | :--- |
| **Phase 1** | **Salah** | Cloud Setup & Data Explorer | Création du projet/dataset BigQuery Sandbox (`austin_bike_lab`), inspection du schéma et métadonnées. |
| **Phase 2** | **Rida** | SQL Data Analyst | Audit de qualité, conversion fuseau horaire (`UTC` → `America/Chicago`), requête SQL des **heures de pointe** + médiane (`APPROX_QUANTILES`) + segmentation Semaine/Week-end, exports CSV et graphiques. |
| **Phase 3** | **Abdo** | Baseline Benchmarking | Table non partitionnée (`trips_unpartitioned`), exécution sans cache, capture du **volume lu (Avant)**. |
| **Phase 3** | **Chouaib** | Partitioning Engineer | DDL de partitionnement par date (`trips_partitioned`), exécution de la même requête, preuve du *partition pruning* **(Après)**. |
| **Phase 4** | **Abdollah** | Comparison & Report Lead | Tableau comparatif Avant/Après (% de réduction du volume lu), rapport final et coordination de la démo. |

---

## Structure du Dépôt GitHub

```text
├── README.md
├── sql/
│   ├── 01_setup_exploration.sql        # Exploration & métadonnées (Salah)
│   ├── 02_peak_hours_analysis.sql      # Audit, heures de pointe, médiane & Weekday/Weekend (Rida)
│   ├── 03_baseline_unpartitioned.sql   # Requête baseline sans partitionnement (Abdo)
│   └── 04_partitioned_optimization.sql # DDL & requête optimisée partitionnée (Chouaib)
├── data/
│   ├── hourly_peak_demand.csv          # Résultats exportés des trajets par heure (Rida)
│   └── weekday_vs_weekend.csv          # Segmentation horaire Semaine vs. Week-end (Rida)
├── assets/
│   ├── peak_hours_chart.png            # Graphique des heures de pointe (Rida)
│   ├── weekday_vs_weekend_chart.png    # Graphique comparatif Semaine vs. Week-end (Rida)
│   ├── baseline_job_metrics.png        # Capture Job Info - Avant (Abdo)
│   └── partitioned_job_metrics.png     # Capture Job Info - Après (Chouaib)
└── docs/
    └── Projet10_Rapport_Final.pdf      # Présentation / Rapport final (Abdollah)
