# Lot 2 : Ingestion des données et installation du SID

Ce document décrit l'implémentation du Lot 2, en se concentrant sur l'installation de la structure du SID et l'ingestion des données (scripts Python) sur Snowflake. L'alimentation des tables est entièrement couverte dans le Lot 3 pour plus de simplicité.

## Installation du SID (Lot 2.1)

Le processus d'installation initiale du Système d'Information Décisionnel (SID) est géré par le script Python install_sid.py présent dans le dossier scripts/. Le traitement d'installation n'est pas quotidien mais fait une seule fois au déploiement du projet. Le script doit être idempotent et toujours se terminer sans erreur. Il est utilisable via Airflow mais également depuis le main.py pour un usage en ligne de commande directe. Il suffit de lancer la commande suivante depuis la racine du projet :

```bash
python main.py -S
```

Note1 : Il faut que le fichier .env ait bien été configuré selon l'example .env.example. 
Note2 : le fichier main enchaîne ensuite automatiquement avec l'ingestion. 

### Déroulement du script d'installation

- On se connecte à Snowflake via le connecteur `SFConnector` (dans utils.py)
- Ensuite on exécute les scripts SQL d'installation des tables et vues du SID, dans l'ordre suivant (présent dans le dossier `sql_sources/` du projet) :
  1. `create_schema.sql` : création des databases et schémas (STG, SOC, TCH, WRK) 
  2. `create_stg.sql` : création des tables de la couche STG (Staging)
  3. `create_soc.sql` : création des tables de la couche SOC (Socle)
  4. `create_tch.sql` : création des tables de la couche TCH (Technique)
- Les erreurs sont gérées avec loguru pour journaliser les erreurs et les status d'exécution.

- **Gestion des tables** :
  - Les tables de la couche `STG` (Staging) sont systématiquement recréées à chaque exécution (script `create_stg.sql` : DROP puis CREATE).
  - Les tables des couches `SOC` (Socle) et `TCH` (Technique) sont créées uniquement si elles n'existent pas (`CREATE IF NOT EXISTS`), via les scripts `create_soc.sql` et `create_tch.sql`. Elles ne sont pas recréées si elles existent déjà.

## Ingestion des données (Lot 2.2)

Le développement des scripts d'alimentation des tables de `STG` permet de charger les fichiers plats (txt) dans les tables `STG` de Snowflake. Cette étape est réalisée par le script ingest_data.py.

### Fonctionnement du script
1. **Identification** : Il parcourt un dossier quotidien spécifique (par ex. `BDD_HOSPITAL_20260430`). Le nom de la table STG cible est déduit du nom du fichier (ex: `CHAMBRE_20260430.txt` -> table `CHAMBRE`).
2. **Validation** : Il utilise le fichier de configuration schema.json pour vérifier que la table est connue et valide la correspondance entre les colonnes du fichier plat et le schéma cible.
3. **Préparation & Insertion** :
   - Les données de la table STG cible existante sont d'abord purgées (commande `DELETE FROM`).
   - Le script lit le fichier et construit dynamiquement une unique requête SQL `INSERT INTO` (insertion multiple) avec les données nettoyées (échappement des quotes).
   - L'insertion finale dans Snowflake s'effectue via le connecteur Snowflake (`SFConnector` dans `utils.py`).

> **Mode local** : ce document décrit l'exécution sur Snowflake. Avec `DWH_MODE=local`, le même script utilise le connecteur DuckDB et les variantes de `sql_sources/duckdb/`. Voir le README à la racine.
