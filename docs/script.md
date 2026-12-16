# Script de Démonstration Live & Soutenance (3 à 5 minutes)

**Projet 10 :** Austin Bike Trips Analysis & Query Cost Reduction  
**Équipe :** Salah · Rida · Abdo · Chouaib · Abdollah (Coordinateur)

---

## 1. Déroulé minuté de la présentation (4 min 15 s)

### 0:00 – 0:45 | Salah — *Cloud Setup & Exploration*
- **Support affiché** : Console BigQuery (`austin-bike-project-516320` → `austin_bike_lab`) + `assets/phase1_schema.png` / `phase1_missing_values.jpg`.
- **Ce qu'il dit** :
  > *« Nous avons travaillé sur Google Cloud BigQuery Sandbox, un service Cloud Public PaaS Serverless, en interrogeant le dataset public Austin Bikeshare (DaaS). Après avoir créé le dataset `austin_bike_lab` en région US et partagé les droits IAM (Data Editor & Job User) à l'équipe, j'ai audité la table : **2 916 659 trajets** pour **317,26 Mo**, couvrant de décembre 2013 à août 2026. Point clé : `start_time` contient **0 valeur nulle**, ce qui en fait une clé fiable pour l'analyse horaire et le partitionnement. »*

### 0:45 – 1:30 | Rida — *Analyse SQL des Heures de Pointe*
- **Support affiché** : `sql/02_peak_hours_analysis.sql` + `assets/Austin Bikeshare _ Demande horaire de trajets.png`.
- **Ce qu'il dit** :
  > *« J'ai écrit la requête analytique d'agrégation par heure avec `EXTRACT(HOUR FROM start_time)`, moyenne et médiane (`APPROX_QUANTILES`). On observe que le pic global de demande se situe entre **15h et 18h**, avec un maximum à **17h00–17h59** (**245 616 trajets**, soit **8,42 %** du total), contre seulement **4 220 trajets** à 4h du matin. La durée médiane (~10–12 min) est nettement inférieure à la moyenne (~25 min) à cause de quelques trajets très longs. »*

### 1:30 – 2:15 | Abdo — *Benchmark Baseline (Avant Partitionnement)*
- **Support affiché** : `sql/03_baseline_unpartitioned.sql` + `assets/baseline_query_cache_off.jpg` + `assets/baseline_job_metrics.jpg`.
- **Ce qu'il dit** :
  > *« Pour mesurer le coût avant optimisation dans des conditions équitables, nous avons copié les données dans une table non partitionnée et **désactivé le cache BigQuery** (*Use cached results* décoché) afin d'éviter une lecture à 0 octet. Sur la requête filtrée sur l'année **2022**, BigQuery est obligé de scanner les **2 916 659 lignes** : il traite **94,80 Mo**, facture **95 Mo** et met **707 ms** (*8 296 ms* de slots). »*

### 2:15 – 3:10 | Chouaib — *Contraintes Sandbox, Partitionnement & Partition Pruning*
- **Support affiché** : `assets/sandbox_limit_4000_partitions.png`, `assets/sandbox_limit_60day_expiration.png`, `sql/04_partitioned_optimization.sql`, `assets/partitioned_execution_graph.jpg`.
- **Ce qu'il dit** :
  > *« En créant la table partitionnée par `DATE(start_time)`, nous avons découvert deux vraies limites du mode gratuit **BigQuery Sandbox** : d'abord un maximum de **4 000 partitions par requête** (le dataset compte ~4 540 jours), puis l'expiration obligatoire à **60 jours** qui vide immédiatement les partitions historiques. Nous avons résolu cela proprement sans carte bancaire grâce au partitionnement **`RANGE_BUCKET` par année** (14 partitions, les **2 916 659 lignes** conservées). En relançant exactement la même requête 2022 (cache désactivé), le graphe d'exécution prouve le **Partition Pruning** : BigQuery ne lit que **316,98 k lignes**, soit **10,28 Mo** traités et **11 Mo** facturés en **495 ms**. »*

### 3:10 – 4:15 | Abdollah — *Comparaison Avant/Après, Coût FinOps & Conclusion*
- **Support affiché** : `assets/before_after_comparison_chart.png` + `docs/Projet10_Rapport_Final.pdf`.
- **Ce qu'il dit** :
  > *« En conclusion, pour un résultat analytique 100 % identique (pic 2022 à 17h avec **25 757 trajets**, soit **8,13 %**), le partitionnement réduit :*
  > *- les **octets traités de 89,16 %** (`94,80 Mo` → `10,28 Mo`, soit 9,2× moins) ;*
  > *- les **octets facturés de 88,42 %** (`95 Mo` → `11 Mo`) ;*
  > *- les **lignes lues de 89,13 %** et le **temps d'exécution de 29,99 %** (`707 ms` → `495 ms`).*
  > *Au tarif BigQuery On-Demand (`\$6,25 / TiB`), sur un tableau de bord exécutant 100 000 requêtes par mois, la facture chute de **\$56,62 à \$6,56/mois** (soit **\$600,81 économisés par an**), et sur une table d'entreprise de 10 To on économiserait plus de **\$5 500/mois** pour 100 requêtes. Ce projet démontre l'importance du **FinOps** dans un Cloud **PaaS Serverless** facturé à l'usage. Merci pour votre attention, nous sommes prêts pour vos questions. »*

---

## 2. Fiche Questions / Réponses du Jury (Professeur)

1. **Quel modèle Cloud utilisez-vous ?**
   > Un **Cloud Public** (GCP) en modèle **PaaS *Serverless*** (BigQuery, aucun serveur ni cluster à gérer), combiné au **DaaS** (*Data-as-a-Service*) pour le dataset public Austin Bikeshare.

2. **Comment fonctionne BigQuery sous le capot ?**
   > Il **sépare le stockage du calcul** (allocation dynamique de *slots*), utilise un **stockage colonnaire** (la table fait `339,51 Mo`, mais la requête *Avant* ne lit déjà que `94,80 Mo` en ne lisant que 4 colonnes) et un moteur distribué en arbre (**Dremel**).

3. **Pourquoi avoir désactivé le cache ?**
   > Parce que BigQuery met en cache les résultats pendant ~24h et renvoie `0 o` traités au 2e lancement. Décocher *Utiliser les résultats mis en cache* garantit une mesure à froid réelle et honnête.

4. **Qu'est-ce que le *Partition Pruning* ?**
   > C'est la capacité du moteur à consulter les métadonnées des partitions et à **n'ouvrir que la partition concernée** par le filtre `WHERE` (`trip_year = 2022`), en ignorant les 13 autres années (`316,98 k` lignes lues au lieu de `2 916 659`).

5. **Pourquoi ne pas avoir gardé `PARTITION BY DATE(start_time)` ?**
   > Nous l'avons testé et documenté : BigQuery Sandbox bloque au-delà de 4 000 partitions par requête et supprime automatiquement toute partition temporelle de plus de 60 jours sans compte de facturation. Le partitionnement `RANGE_BUCKET` par année contourne cette limitation Sandbox tout en démontrant le même *partition pruning*. Avec un compte facturé (`partition_expiration_days = NULL`), `DATE(start_time)` serait idéal pour des requêtes sur un seul jour ou un seul mois.

6. **Quelle est la différence entre *Octets traités* et *Octets facturés* ?**
   > *Octets traités* (`94,80 Mo` / `10,28 Mo`) est le volume réel lu par BigQuery ; *Octets facturés* (`95 Mo` / `11 Mo`) est le volume facturé, arrondi au mégaoctet supérieur (avec un minimum de `10 Mo` par table référencée).

7. **Pourquoi ne voyais-tu pas l'historique des jobs de tes coéquipiers dans BigQuery ?**
   > Par application du principe IAM du **moindre privilège** : le rôle `BigQuery Job User` permet d'exécuter ses propres requêtes et de voir son historique personnel, mais pas de lister les jobs des autres utilisateurs du projet.

8. **Dans quel cas le partitionnement n'aurait-il aucun effet ?**
   > Si la requête n'a **aucun filtre `WHERE`** sur la colonne de partitionnement (ex. agrégation sur tout l'historique 2013–2026) ou si elle applique une fonction qui empêche l'élagage de partitions.
