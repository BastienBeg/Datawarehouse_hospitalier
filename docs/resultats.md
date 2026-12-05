# Résultats

Ce document rassemble les chiffres et les résultats que l'on peut réellement lire dans le projet. Chaque section indique d'où vient l'information. Les diapositives et le PDF du Lot 1 ne sont plus versionnés dans ce dépôt, pour l'alléger : ce qu'ils contenaient d'exploitable est repris ici. Le rapport Power BI est conservé dans `docs/Lot 4/rapport_fin.pbix`.

Deux sources différentes sont utilisées :

- **Mesures** : relevées en rejouant la pipeline en mode local (DuckDB) sur les données de `data/`, avec un script de rejeu jour par jour sans Airflow (depuis retiré du dépôt), puis depuis Airflow dans Docker.
- **Livrables d'origine** : lus dans `rapport_fin.pbix`, `Présentation NF26.pptx` et `.pdf`, `Livrable Lot 1.pdf`.

## 1. Données sources

| Mesure | Valeur |
|---|---|
| Période couverte | du 29/04/2026 au 10/05/2026 (12 dossiers `BDD_HOSPITAL_YYYYMMDD`) |
| Fichiers | 84 (7 par jour) |
| Lignes de données (hors en-têtes), 12 jours cumulés | 102 240 |

Lignes de données par table source, cumulées sur les 12 jours :

| Table STG | Lignes | Mode de chargement (d'après `dbt/models/sources.yml`) |
|---|---:|---|
| CHAMBRE | 9 444 | Full load |
| MEDICAMENT | 24 000 | Full load |
| PERSONNEL | 2 400 | Full load |
| PATIENT | 13 928 | Delta |
| CONSULTATION | 13 928 | Delta |
| HOSPITALISATION | 10 762 | Delta |
| TRAITEMENT | 27 778 | Delta |

Les tables en full load sont renvoyées en entier chaque jour (par exemple 787 chambres par fichier), ce qui explique leurs totaux élevés.

## 2. Structure du projet dbt

| Élément | Valeur |
|---|---|
| Modèles WRK (tables recréées à chaque run) | 12 |
| Modèles SOC (incrémentaux) | 10 (3 tables `R_` et 7 tables `O_`) |
| Tests exécutés par `dbt build` | 164 |
| Types de tests utilisés | `not_null`, `unique`, `relationships`, `accepted_values` |
| Tables de suivi (TCH) | 2 : `T_SUIV_RUN` et `T_SUIV_TRMT` |

## 3. Résultat de la pipeline rejouée jour par jour

Le script de rejeu ingérait chaque jour dans STG puis lançait `dbt build`.

| Mesure | Valeur |
|---|---|
| Jours traités | 12 |
| Résultat de chaque `dbt build` | 191 réussis sur 191 (modèles, tests et hooks) |
| Runs enregistrés dans `T_SUIV_RUN` | 12, tous au statut `OK` |
| Traitements enregistrés dans `T_SUIV_TRMT` | 264 (12 jours x 22 modèles), tous au statut `OK` |
| Durée totale | environ 45 secondes (WSL2, DuckDB, ordre de grandeur indicatif) |

Lignes présentes dans la couche SOC après les 12 jours :

| Table SOC | Lignes |
|---|---:|
| R_ROOM | 787 |
| R_MEDC | 2 000 |
| R_PART | 12 513 |
| O_STFF | 200 |
| O_INDV | 12 513 |
| O_TELP | 12 313 |
| O_ADDR | 12 313 |
| O_CONS | 13 928 |
| O_HOSP | 10 762 |
| O_TRET | 27 778 |

Quelques recoupements avec les sources :

- `O_CONS`, `O_HOSP` et `O_TRET` contiennent autant de lignes que les fichiers sources cumulés (13 928, 10 762 et 27 778).
- `R_PART` contient 12 313 patients et 200 membres du personnel, soit 12 513 lignes, comme `O_INDV`.
- `O_TELP` et `O_ADDR` ont 12 313 lignes, soit autant que de patients distincts dans `R_PART`. Les fichiers PATIENT cumulent 13 928 lignes pour 12 313 identifiants distincts : 1 510 identifiants reviennent sur plusieurs jours avec des valeurs identiques, et la fusion sur la clé les ramène à une seule ligne.
- Les consultations couvrent la période du 29/04/2026 01:01:41 au 10/05/2026 23:59:12.

`R_PART` par type de tiers : Patient 12 313, Generaliste 80, Chirurgien 67, Dermatologiste 42, Dentiste 9, Cardiologue 2.

Le même rattrapage lancé depuis Airflow (Docker, `dag_loader`, du 30/04 au 11/05/2026) donne 12 exécutions réussies sur 12 en 16 min 34 s, avec les mêmes volumétries dans le socle. `T_SUIV_TRMT` y contient aussi 264 lignes `OK`, mais `T_SUIV_RUN` en contient 528 (44 par jour) au lieu de 12, car Cosmos lance un process dbt, donc un run, par tâche (22 `run` et 22 `test` par jour).

Ces chiffres ont été obtenus avec dbt Fusion 2.0.14 et DuckDB 1.4.4. Le mode Snowflake, qui est la référence du projet, n'a pas pu être rejoué lors de la préparation de ce dépôt (pas de compte disponible).

## 4. Règles de qualité en place

Lues dans `dbt/models/travail/*.sql`, `dbt/models/*/schema.yml` et `dbt/models/sources.yml`.

- **Typage en WRK** : tous les champs STG (VARCHAR) sont castés vers leur type cible (entiers, dates, timestamps).
- **Rejet des lignes incomplètes en WRK** : une ligne est écartée si un champ obligatoire est nul ou vide. Par exemple, `wrk_consultation` exige `ID_CONSULT`, `POIDS_PATIENT`, `TS_DEBUT_CONSULT` et `TS_FIN_CONSULT`, et `wrk_adress` exige le numéro de voie, le libellé de voie, le code postal et les deux timestamps.
- **Clés de substitution** : `PART_ID` et `MEDC_ID` sont calculés par `MD5_NUMBER_LOWER64` sur les colonnes naturelles, avec un `coalesce` pour les valeurs nulles.
- **Tests sur les sources** (`sources.yml`) : `not_null` sur les colonnes obligatoires, et `accepted_values` (`'True'`, `'False'`) pour `INDIC_DIABETE` et `INDIC_HOSPI`.
- **Tests sur WRK et SOC** (`schema.yml`) : unicité des clés, non nullité, et `relationships` entre les tables SOC (par exemple `O_CONS` vers `O_STFF` et `O_INDV`, `O_HOSP` vers `R_ROOM`).
- **Suivi de traitement** : chaque modèle écrit une ligne dans `T_SUIV_TRMT` (statut `ENC`, puis `OK`), et chaque run une ligne dans `T_SUIV_RUN`. Exception : `R_PART` n'a pas d'`EXEC_ID` (voir `docs/Lot 3/Readme_lot_3.md`).
- **Contrôle du schéma à l'ingestion** : les colonnes du fichier doivent correspondre exactement à `scripts/schema.json`, sinon le fichier est rejeté.

## 5. Rapport Power BI (`rapport_fin.pbix`, Lot 4)

Le fichier a été ouvert pour en lire la structure. Ce qui est lisible :

- 1 page contenant 9 visuels : 2 segments de période (consultation et hospitalisation), 1 filtre sur la pathologie (`O_CONS.PATH_DSC`), 3 cartes et 3 graphiques.
- Le modèle importe les 10 tables SOC : `O_ADDR`, `O_CONS`, `O_HOSP`, `O_INDV`, `O_STFF`, `O_TELP`, `O_TRET`, `R_MEDC`, `R_PART`, `R_ROOM`.
- Mesures utilisées : `Somme_qty_med`, `NB_medecin`, `Age Moyen`, `Chambre_vide`, `Nombre de nuit`.

Les valeurs affichées par le rapport ne sont pas lisibles dans le fichier (le modèle de données est compressé), aucun chiffre n'en est donc repris.

Les six questions métier traitées, telles qu'elles figurent dans les diapositives :

1. Quel a été l'âge moyen des patients qui ont eu une certaine pathologie durant une certaine période ?
2. Quel médicament a été le plus prescrit (en quantité) pour une certaine pathologie durant une certaine période ?
3. Combien de chambres ont accueilli des patients diagnostiqués d'une certaine pathologie durant une certaine période ?
4. Quelle est la proportion de médecins (par spécialité) qui ont diagnostiqué une certaine pathologie durant une certaine période ?
5. Quelle est la proportion de patients hospitalisés qui sont restés au moins une nuit durant une certaine période ?
6. Combien de chambres n'ont pas été occupées durant une certaine période ?

## 6. Ce que disent les livrables de l'équipe

### Livrable du Lot 1 (PDF)

- Méthode de travail : agile Scrum, avec suivi des tâches sur GitLab (UTC).
- Outils cités : Snowflake, Visual Studio Code avec dev container, dbt Core, Power BI. Le projet utilise finalement dbt Fusion.
- Le modèle physique de données est fourni dans `docs/Lot 1/MPD_UML.puml`, avec un rendu `MPD_UML.svg`.

### Diapositives de la présentation finale

- Découpage en 4 lots : environnement et UML (Lot 1), schémas, scripts d'ingestion et premiers modèles dbt (Lot 2), modèles WRK et SOC, macros et début d'Airflow (Lot 3), DAGs avec Cosmos et rapport Power BI (Lot 4).
- Difficultés citées pour le Lot 3 : chargement des tables dans le mauvais sens, clés de substitution, `EXEC_ID`.
- Pipeline finale : descriptions des modèles et tests en YAML, tâches Airflow créées et organisées avec Cosmos.
- Axes d'amélioration cités : gérer la suppression des données en full load, et ajouter des macros pour suivre les mises à jour des adresses et des téléphones.
- Apports cités : dbt, Airflow et Power BI, travail en équipe avec Scrum, un datawarehouse dans un contexte concret, notions de déploiement avec Docker.

Les diapositives ne contiennent aucune volumétrie ni aucun résultat chiffré.
