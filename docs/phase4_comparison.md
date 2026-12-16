# Phase 4 — Comparaison Avant/Après, FinOps & Contrôle Qualité (Abdollah)

**Projet 10 :** Austin Bike Trips Analysis & Query Cost Reduction  
**Plateforme :** Google Cloud BigQuery Sandbox (`austin-bike-project-516320`, dataset `austin_bike_lab`)  
**Responsable Phase 4 :** Abdollah (*Comparison & Report Lead*)

---

## 1. Synthèse Comparative : Avant vs. Après Partitionnement

Les deux requêtes ont été exécutées sur **exactement le même schéma** (`2 916 659` lignes, `339,51 Mo` logiques), avec la **même requête analytique** sur l'année **2022** (`WHERE trip_year = 2022`) et le **cache BigQuery désactivé** (*Utiliser les résultats mis en cache* décoché — preuve : `assets/baseline_query_cache_off.jpg`).

| Métrique BigQuery | Avant (Table non partitionnée) | Après (Table partitionnée) | Différence | Réduction / Gain |
| :--- | :---: | :---: | :---: | :---: |
| **Octets traités** (*Bytes processed*) | `94,80 Mo` | **`10,28 Mo`** | `-84,52 Mo` | **`-89,16 %`** *(9,22× moins)* |
| **Octets facturés** (*Bytes billed*) | `95 Mo` | **`11 Mo`** | `-84 Mo` | **`-88,42 %`** *(8,64× moins)* |
| **Lignes lues** (`S00: Input`) | `2 916 659` | **`316,98 k`** | `-2 599 679` | **`-89,13 %`** |
| **Durée d'exécution** | `707 ms` | **`495 ms`** | `-212 ms` | **`-29,99 %`** |
| **Temps de slots** (*Slot ms*) | `8 296 ms` | **`6 096 ms`** | `-2 200 ms` | **`-26,52 %`** |
| **Résultats retournés** | 24 lignes (pic 17h : `25 757` trajets) | 24 lignes (pic 17h : `25 757` trajets) | Identique | **100 % exact** |

![Comparatif Avant vs Après](../assets/before_after_comparison_chart.png)

> **Preuve du *Partition Pruning*** : Dans le graphe d'exécution (`assets/partitioned_execution_graph.jpg`), le nœud source `S00: Input` n'a lu que **`316,98 k` enregistrements** (uniquement la partition `2022`), ignorant les 13 autres partitions (`2013`–`2021` et `2023`–`2026`).

---

## 2. Modélisation Financière (*BigQuery On-Demand FinOps*)

Tarification officielle Google Cloud BigQuery *On-Demand* (multi-région `US`) :
- **Prix unitaire** : **`$6,25` par TiB** scanné (`1 TiB = 1 048 576 MiB`).
- **Palier gratuit (*Free Tier*)** : `1 TiB` de requêtes gratuit par mois, puis facturation à l'usage avec un minimum de `10 Mo` par table référencée.

| Scénario d'usage (coût marginal On-Demand) | Volume facturé (Avant → Après) | Coût Avant | Coût Après | Économie |
| :--- | :---: | :---: | :---: | :---: |
| **1 requête** *(coût unitaire)* | `95 Mo` → `11 Mo` | `$0,000566` | `$0,000066` | **`-88,42 %`** |
| **1 000 requêtes / mois** *(PME / équipe BI)* | `92,77 GiB` → `10,74 GiB` | `$0,57` | `$0,07` | **`$0,50 / mois`** |
| **100 000 requêtes / mois** *(tableaux de bord)* | `9,06 TiB` → `1,05 TiB` | `$56,62 / mois` (`$679,49 / an`) | **`$6,56 / mois`** (`$78,68 / an`) | **`$50,07 / mois`** (**`$600,81 / an`**) |
| **Échelle Entreprise** *(table `10 TiB`, 100 req./mois, ratio `-88,42 %`)* | `1 000 TiB` → `115,79 TiB` | `$6 250,00 / mois` | **`$723,68 / mois`** | **`$5 526,32 / mois`** (**`$66 315,79 / an`**) |

---

## 3. Contraintes BigQuery Sandbox rencontrées & Solution Option 1

Lors de la revue technique Phase 4, l'équipe a mis en évidence **deux contraintes réelles de Google BigQuery Sandbox** sur les données historiques (`2013-12-12` → `2026-08-31`) :

1. **Limite de 4 000 partitions par requête** (`assets/sandbox_limit_4000_partitions.png`) :
   - La commande `CREATE OR REPLACE TABLE ... PARTITION BY DATE(start_time)` sur ~13 ans échoue avec l'erreur : *`Too many partitions produced by query, allowed 4000, query produces at least 4540 partitions`*.
2. **Expiration automatique de 60 jours en BigQuery Sandbox** (`assets/sandbox_limit_60day_expiration.png`) :
   - Même en chargeant `trips_partitioned` en 2 lots (`< 2020` et `>= 2020`) pour obtenir les `4 540` partitions journalières, **BigQuery Sandbox force une expiration de 60 jours sur chaque partition temporelle** à partir de sa date (`DATE(start_time) + 60 jours`). En décembre 2026, toutes les partitions historiques expiraient immédiatement (`Nombre de lignes = 0`, `Octets traités = 0 o`), car `partition_expiration_days = NULL` est bloqué sans compte de facturation.

### Solution adoptée (Option 1 — 100 % compatible BigQuery Sandbox)
- Utilisation de **`PARTITION BY RANGE_BUCKET(trip_year, GENERATE_ARRAY(2013, 2028, 1))`** sur `trip_year = EXTRACT(YEAR FROM start_time)` dans `sql/04_partitioned_optimization.sql`.
- **Pourquoi ça fonctionne** : le partitionnement par plage d'entiers ne subit pas l'expiration individuelle par partition de 60 jours en Sandbox : les **`2 916 659` lignes** sont intégralement conservées et le *partition pruning* fonctionne à l'identique (`-89,16 %`).
- *(Note méthodologique : durant la vérification Phase 4, les tests ont été validés sur la paire `_bench` afin de préserver intactes les tables initiales d'Abdo et Chouaib. Le script `sql/04_partitioned_optimization.sql` formalise la procédure Option 1 propre sur `trips_unpartitioned` et `trips_partitioned`.)*

### Message prêt à envoyer à Abdo & Chouaib pour harmoniser leurs tables (Option 1)
> *« Salut les gars, en préparant le rapport final j'ai détecté pourquoi `trips_partitioned` retombait à 0 ligne : BigQuery Sandbox supprime automatiquement les partitions `DATE(start_time)` de plus de 60 jours. Avec `RANGE_BUCKET(trip_year, GENERATE_ARRAY(2013, 2028, 1))`, on garde les 2 916 659 lignes et on obtient **-89,16 %** de données scannées (`94,80 Mo -> 10,28 Mo`). Les requêtes Option 1 sont prêtes dans `sql/04_partitioned_optimization.sql` pour que vous puissiez mettre à jour vos 2 tables avant la démo si besoin ! »*

---

## 4. Contrôle Qualité (Revue Finale Phase 4)

- **Cohérence du benchmark** : cache désactivé confirmé (`Aucun résultat mis en cache`), résultats identiques (`24` lignes, pic 2022 à `17:00` avec `25 757` trajets soit `8,13 %`), schéma identique des deux côtés.
- **Note QA sur la Phase 2 (Rida)** : dans `sql/02_peak_hours_analysis.sql`, la requête principale (`Hourly_peak_demand.csv`) utilise correctement `EXTRACT(HOUR FROM start_time)` (pic à `17h`, `245 616` trajets, `8,42 %`) car les horodatages du dataset public sont déjà en heure locale sous étiquette UTC ; en revanche, la 2e requête `weekday_vs_weekend` (ligne 45) applique encore `DATETIME(start_time, "America/Chicago")`, ce qui décale de 5–6 h le graphique Semaine vs. Week-end (`12h` en semaine et `9h` le week-end).
- **Note QA sur le `README.md`** : les exports CSV/PNG de la Phase 2 portent des noms descriptifs (`Hourly_peak_demand.csv`, `Austin Bikeshare _ Demande horaire de trajets.png`) légèrement différents des noms génériques listés initialement dans `README.md`.

---

## 5. Modèle Cloud & Architecture BigQuery (Synthèse Soutenance)

- **Déploiement** : **Cloud Public** (Google Cloud Platform — BigQuery Sandbox).
- **Modèle de service** : **PaaS *Serverless*** (*Serverless Data Warehouse* — aucune VM ni cluster à administrer) + **DaaS** (*Data-as-a-Service* via `bigquery-public-data`).
- **Mécanismes clés** :
  1. **Séparation Stockage / Calcul** : allocation dynamique de *slots* uniquement pendant la requête.
  2. **Stockage colonnaire** : la table fait `339,51 Mo` logiques, mais la requête *Avant* ne lit que `94,80 Mo` en ne lisant que 4 colonnes.
  3. **Exécution parallèle (*Dremel*) & *Partition Pruning*** : `S00: Input` passe de `2 916 659` à `316,98 k` lignes lues.
  4. **IAM (Moindre Privilège)** : Salah (*Owner*) accorde `BigQuery Data Editor` + `BigQuery Job User` aux coéquipiers.
