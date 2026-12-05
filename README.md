![Datawarehouse hospitalier](docs/img/banner.svg)

# Datawarehouse hospitalier (NF26 SmartTeem)

Pipeline ELT qui alimente un datawarehouse d'établissement de santé à partir de fichiers plats quotidiens : ingestion en Python, transformations avec **dbt**, orchestration avec **Apache Airflow**. Il tourne sur **Snowflake** (moteur de référence) et, sans compte cloud, sur **DuckDB**.

Projet de l'UV NF26 (Data-warehouse et outils décisionnels) de l'UTC, réalisé en équipe de six avec Smart Teem comme client. Voir [Licence](#licence) pour le code et les données.

## Architecture

![Architecture](docs/img/architecture.svg)

Le datawarehouse est découpé en quatre bases, une par rôle :

| Base | Rôle | Cycle de vie |
|---|---|---|
| **STG** | Copie brute des fichiers sources, tout en `VARCHAR` | Tables recréées à chaque run |
| **WRK** | Typage, nettoyage et contrôle qualité (12 modèles dbt) | Tables recréées à chaque run |
| **SOC** | Socle historisé, le datawarehouse final (10 modèles dbt) | Modèles incrémentaux, jamais recréés |
| **TCH** | Suivi des exécutions (`T_SUIV_RUN`, `T_SUIV_TRMT`) | Alimentée par des macros dbt |

Dans le socle, les tables `R_` sont des tables de référence (chambres, médicaments, tiers) et les tables `O_` portent les objets métier (individus, personnel, téléphones, adresses, consultations, hospitalisations, traitements). Le modèle physique est décrit dans [docs/Lot 1/MPD_UML.puml](docs/Lot%201/MPD_UML.puml), avec un rendu [MPD_UML.svg](docs/Lot%201/MPD_UML.svg).

Chaque jour, Airflow ingère le dossier de la veille dans STG, puis exécute les modèles dbt dans l'ordre du graphe de dépendances. Cosmos transforme chaque modèle dbt en une tâche Airflow, et les tests de chaque modèle tournent juste après lui : si un test échoue, les modèles qui en dépendent ne sont pas exécutés.

## Jeu de données

Les fichiers sources sont un jeu **synthétique** à visée pédagogique : 12 dossiers `BDD_HOSPITAL_YYYYMMDD` du 29/04/2026 au 10/05/2026, avec 7 fichiers par jour (patients, personnel, consultations, hospitalisations, traitements, médicaments, chambres), soit 102 240 lignes de données au total. Ils sont dans `data/`.

Ces données ne sont pas couvertes par la licence MIT du code et ne doivent pas être recopiées ailleurs : voir [DATA_LICENSE.md](DATA_LICENSE.md).

## Comment lancer

Le projet est dockerisé : la démo se fait depuis l'interface d'Airflow, sans compte cloud (le moteur par défaut est DuckDB, voir plus bas pour Snowflake).

### Démo avec Docker et Airflow

Prérequis : Docker et Docker Compose.

```bash
cp .env.example .env
docker compose up --build
```

Puis, dans le navigateur :

1. Ouvrir `http://localhost:8080` (pas d'identifiants à saisir).
2. Dans la liste des DAGs, **activer** `dag_sid` avec l'interrupteur à gauche. Il se lance une seule fois et crée les bases et les tables (STG, WRK, SOC, TCH).
3. **Activer** `dag_loader`, puis le déclencher en rattrapage : `Déclencher` > `Rattrapage` (Backfill), du **30/04/2026** au **11/05/2026**. Chaque exécution ingère le dossier de la veille (de `BDD_HOSPITAL_20260429` à `BDD_HOSPITAL_20260510`), puis lance les modèles dbt.
4. Suivre l'avancement dans la vue Graph : une tâche Airflow par modèle dbt, avec ses tests juste après. Un DAG laissé en pause ne s'exécute pas, même si un rattrapage est demandé.

Un DAG activé sans rattrapage ne fait rien d'utile ici : la planification `@daily` ne vise que les dates du projet (avril et mai 2026).

Les bases sont écrites dans `warehouse/` (`stg.duckdb`, `wrk.duckdb`, `soc.duckdb`, `tch.duckdb`). Pour les interroger sans rien installer sur la machine :

```bash
docker compose exec airflow python -c "import duckdb; c = duckdb.connect(); c.execute(\"ATTACH '/workspaces/nf26_smartteam/warehouse/soc.duckdb' AS soc (READ_ONLY)\"); print(c.execute('select count(*) from soc.public.o_cons').fetchall())"
```

### Visualiser les données (dashboard)

Une fois le rattrapage terminé, un dashboard Streamlit lit le socle (couche SOC) et reprend les questions métier du rapport Power BI : âge moyen, médicaments les plus prescrits, médecins par spécialité, durée des séjours et chambres utilisées, pour une période et une pathologie au choix.

```bash
docker compose up dashboard
```

Il est alors disponible sur `http://localhost:8501`. Le code est dans [dashboard/](dashboard/).

![Dashboard](docs/img/dashboard.png)

### Arrêter et remettre la démo à zéro

```bash
docker compose down
```

Pour repartir de zéro (bases, logs, base de métadonnées d'Airflow et fichiers générés), supprimer ensuite `warehouse/`, `logs/`, `airflow.db*`, `airflow.cfg`, `dbt/target`, `dbt/logs` et `dbt/dbt_packages`. En une commande :

```bash
docker compose down && rm -rf warehouse logs airflow.db* airflow.cfg dbt/target dbt/logs dbt/dbt_packages
```

Airflow recrée ses fichiers au prochain démarrage, avec de nouvelles clés secrètes.

**Utilisateur du conteneur.** Le conteneur tourne avec l'UID 1000, qui est celui de la plupart des comptes Linux et WSL. Si le vôtre est différent (`id -u`), ajoutez `AIRFLOW_UID` et `AIRFLOW_GID` dans `.env`, pour que les fichiers créés dans le dossier du projet vous appartiennent.

**Dev Container.** Dans VS Code, `Dev Container: Reopen in container` ouvre le projet dans un conteneur de développement qui partage la même image. Le conteneur Airflow est alors lancé automatiquement.

### Comment le mode local fonctionne

Le moteur est dbt Fusion (`pip install dbt`), qui embarque DuckDB : il ne faut pas installer `dbt-duckdb` à côté. Chaque base (STG, WRK, SOC, TCH) est un fichier DuckDB attaché sous le même nom que dans Snowflake, ce qui laisse les modèles inchangés (`STG.public.x`, `SOC.public.x`...). Le module `duckdb` de Python doit rester en version 1.4.x pour écrire des fichiers que Fusion sait relire.

DuckDB n'accepte qu'un seul écrivain à la fois : en mode local, le DAG `dag_loader` exécute donc ses tâches une par une (`max_active_tasks=1`), alors qu'il en lance 4 en parallèle sur Snowflake.

Les réglages se font dans `.env` (modèle : `.env.example`). Deux variables choisissent le moteur : `DWH_MODE` pour l'ingestion Python et `DBT_TARGET` pour dbt, toutes deux à `local` par défaut.

### Mode Snowflake (référence)

Ce mode demande un compte Snowflake. Il n'a pas pu être rejoué lors de la préparation de ce dépôt (voir [Limites](#limites)). La démarche est la même qu'avec DuckDB, en changeant le moteur dans `.env` :

1. Renseigner `DBT_SNOWFLAKE_ACCOUNT`, `DBT_SNOWFLAKE_USER` et `DBT_SNOWFLAKE_PASSWORD` (dans Snowflake : "Account" > "View account details" > "Config file"), puis passer `DWH_MODE` et `DBT_TARGET` à `snowflake`.
2. Lancer `docker compose up --build`, puis suivre les mêmes étapes dans Airflow.

Sans Airflow : `python main.py -S` crée les bases et ingère les fichiers, puis `dbt build`. Le dashboard lit Snowflake avec les mêmes variables `DBT_SNOWFLAKE_*` quand `DWH_MODE=snowflake` (non testé, comme le reste du mode Snowflake).

`airflow.cfg` n'est plus versionné : il est généré au démarrage d'Airflow, avec de nouvelles clés secrètes. Son seul réglage utile, l'accès à l'interface sans identifiants, est devenu la variable `AIRFLOW__CORE__SIMPLE_AUTH_MANAGER_ALL_ADMINS` de `.env.example`.

## Résultats

Première mesure, avec un script de rejeu jour par jour sans Airflow, sur les 12 jours de `data/` :

- 12 `dbt build` réussis, chacun avec 191 éléments sur 191 (22 modèles, 164 tests et les hooks).
- 264 traitements suivis dans `T_SUIV_TRMT` (12 jours x 22 modèles) et 12 runs dans `T_SUIV_RUN`, tous au statut `OK`.
- Dans le socle : 13 928 consultations, 10 762 hospitalisations, 27 778 traitements, 12 313 patients et 200 membres du personnel.

Rejouée dans Docker avec Airflow (rattrapage de `dag_loader` du 30/04 au 11/05/2026, mode local) : 12 exécutions réussies sur 12, avec les mêmes volumétries dans le socle. La durée est d'environ 17 minutes : Airflow lance un process dbt par modèle, et en local les tâches s'exécutent une par une. Un premier essai avec un script de rejeu sans Airflow (retiré depuis du dépôt) prenait environ 45 secondes.

Le détail, les règles de qualité en place et le contenu du rapport Power BI sont dans [docs/resultats.md](docs/resultats.md).

## Structure du dépôt

```
.
├── dags/                  DAGs Airflow (installation, ingestion + dbt, version rapide)
├── dbt/
│   ├── macros/            suivi des runs (TCH) et macros de compatibilité Snowflake / DuckDB
│   ├── models/
│   │   ├── travail/       couche WRK (12 modèles)
│   │   └── socle/         couche SOC (10 modèles)
│   ├── dbt_project.yml
│   └── profiles.yml       cibles "local" (DuckDB) et "snowflake"
├── docs/                  documentation, modèle de données, résultats
├── data/                  jeu de données synthétique (voir DATA_LICENSE.md)
├── scripts/               ingestion Python, connecteurs Snowflake et DuckDB
├── sql_sources/           création des tables Snowflake, variantes DuckDB dans duckdb/
├── main.py                installation du SID et ingestion en ligne de commande
├── dashboard/             dashboard Streamlit (lecture du socle)
├── Dockerfile, docker-compose*.yml, .devcontainer/
└── requirements.txt
```

## Stack

| Rôle | Outil |
|---|---|
| Transformations | dbt Fusion 2.0.14 |
| Orchestration | Apache Airflow 3.2.2 avec astronomer-cosmos |
| Entrepôt de référence | Snowflake |
| Entrepôt local | DuckDB 1.4.4 |
| Ingestion | Python 3.13 (conteneur), connecteurs Snowflake et DuckDB, loguru |
| Environnement | Docker, Dev Container VS Code |
| Reporting | Power BI (rapport du Lot 4 : [docs/Lot 4/rapport_fin.pbix](docs/Lot%204/rapport_fin.pbix)) |

## Documentation

- [docs/Documentation/explications_concepts.md](docs/Documentation/explications_concepts.md) : conteneurs, dbt, ELT, matérialisations et snapshots.
- [docs/Documentation/installation_environnement.md](docs/Documentation/installation_environnement.md) : conteneurs et Dev Container.
- [docs/Documentation/taches_airflow.md](docs/Documentation/taches_airflow.md) : lancer un DAG et rattraper une période.
- [docs/Lot 2/Readme_lot_2.md](docs/Lot%202/Readme_lot_2.md) : installation du SID et ingestion.
- [docs/Lot 3/Readme_lot_3.md](docs/Lot%203/Readme_lot_3.md) : modèles dbt, suivi des traitements et ordonnancement.
- [docs/resultats.md](docs/resultats.md) : chiffres et règles de qualité.

## Limites

- **Le mode Snowflake n'a pas été rejoué** lors de la préparation de ce dépôt public, faute de compte. Les adaptations pour DuckDB sont conçues pour laisser le comportement Snowflake identique, mais cela n'a pas été vérifié sur Snowflake.
- **Environnements testés** : la démo Airflow dans le conteneur Python 3.13 du `Dockerfile` (WSL2), en mode local uniquement.
- **Émulation de `MD5_NUMBER_LOWER64`** : en local, cette fonction Snowflake est recréée à partir de `md5` (64 bits de poids faible, non signés). Elle redonne la valeur de l'exemple de la documentation Snowflake pour `'Snowflake'`, mais n'a pas été comparée à un vrai compte.
- **Écarts de types en local** : `INTEGER` vaut `NUMBER(38,0)` dans Snowflake, mais 32 bits dans DuckDB. Les modèles WRK utilisent donc `BIGINT` et les tables SOC locales `HUGEINT`. Les clés étrangères ne sont pas créées en local (DuckDB les applique, Snowflake non).
- **Versions figées, mais pas tout** : l'image Docker (digest), Airflow et ses dépendances (fichier de contraintes), les paquets Python, dbt Fusion et `dbt_utils` sont fixés à des versions exactes, pour que le projet se reconstruise à l'identique. Deux choses restent téléchargées à l'exécution : le pilote DuckDB de dbt Fusion, et les paquets système Debian du `Dockerfile` (`git`, `build-essential`). Une indisponibilité de ces sources, ou la suppression d'une version sur PyPI, casserait la construction.
- **`dag_loader_fast`** lance un seul `dbt run` sans les tests : plus rapide, mais moins de contrôles. Pour l'utiliser, activer le DAG puis lancer le rattrapage comme pour `dag_loader` (testé sur 2 jours).
- **STG ne contient qu'un jour à la fois** : chaque ingestion vide la table avant de la recharger. Le suivi dans le temps est assuré par le socle, pas par STG.
- **Suppressions non gérées** : le traitement de la suppression de données en full load et le suivi des changements d'adresse et de téléphone par macros sont cités comme axes d'amélioration dans les diapositives de l'équipe.
- **Le suivi des échecs** reste partiel : en cas d'erreur, dbt n'exécute pas le post-hook de fin de traitement (limite notée dans les macros).
- Les diapositives et le PDF du Lot 1 ne sont plus dans le dépôt, pour l'alléger (voir `docs/resultats.md` pour ce qu'ils contenaient d'exploitable). Le rapport Power BI, lui, est conservé dans `docs/Lot 4/`, mais ne s'ouvre qu'avec Power BI Desktop.

## Licence

Le code est sous licence MIT (voir [LICENSE](LICENSE)). Les données de `data/` ne sont pas couvertes par cette licence (voir [DATA_LICENSE.md](DATA_LICENSE.md)).
