from datetime import datetime
from pathlib import Path
import csv
# from .utils import SFConnector
from utils import SFConnector
import argparse
import json
import sys
from loguru import logger



SCHEMAS_PATH = Path(__file__).resolve().parent / "schema.json"

LOG_DIR = Path(__file__).resolve().parent.parent / "logs"
LOG_DIR.mkdir(exist_ok=True)
LOG_FILE = LOG_DIR / f"ingest_{datetime.now().strftime('%Y%m%d_%H%M%S')}.log"

logger.add(LOG_FILE)


def get_sql_from_file(
    path: Path,
    table_name: str,
    schema_columns: list[str],
    db: str = "STG",
    schema: str = "PUBLIC",
    sep: str = ";",
) -> tuple[str, list[str]]:
    """Génère dynamiquement une unique requête INSERT INTO (Insert Many)
    à partir d'un fichier CSV/TXT. Renvoie également la liste des colonnes utilisées pour l'insertion.

    Params:
        path (Path): chemin d'accès du fichier à lire
        table_name (str): nom de la table SQL qui sera utilisée comme cible d'INSERT.
        schema_columns (list[str]): liste des colonnes du schéma (fichier json).
        db (str): nom de la base de données. Par défaut "STG".
        schema (str): nom du schéma. Par défaut "PUBLIC".
        sep (str): séparateur du fichier (par défaut ";").
    """
    
    if not path.exists():
        logger.error("Fichier introuvable : {path}", path=path)
        raise FileNotFoundError(f"Le fichier {path} est introuvable.")
    if not path.is_file():
        logger.error("Le chemin n'est pas un fichier : {path}", path=path)
        raise FileNotFoundError(
            f"Le chemin fourni ne correspond pas à un fichier : {path}")

    logger.debug(
        "Lecture du fichier {path} pour la table {table_name}", path=path, table_name=table_name)
    

    with open(path, mode="r", encoding="utf-8") as file:
        reader = csv.reader(file, delimiter=sep)

        raw_headers = next(reader)
        csv_columns = [h.strip().upper() for h in raw_headers if h.strip()]
        logger.debug(
            "Colonnes lues dans le fichier {file} : {cols}",
            file=path.name,
            cols=csv_columns,
        )

        # Lectures des lignes de données
        all_rows_values: list[str] = []
        for row_num, row in enumerate(reader, start=2): # start=2 car ligne 1 = entête
            # Ignorer les lignes vides ou composées uniquement de valeurs vides
            if not row or all(val.strip() == "" for val in row):
                continue

            # Construire un mapping colonne -> valeur pour respecter l'ordre du schéma
            row_dict = {
                col: val.strip()
                for col, val in zip(csv_columns, row)
            }
            
            cleaned_values: list[str] = []
            for col in schema_columns:
                raw_val = row_dict.get(col, "")
                # Échappement des apostrophes pour SQL
                escaped_val = raw_val.replace("'", "''")
                cleaned_values.append(f"'{escaped_val}'")

            row_values_joined = ", ".join(cleaned_values)
            all_rows_values.append(f"({row_values_joined})")

    if not all_rows_values:
        logger.warning(
            "Aucune ligne de données trouvée dans le fichier {file}. "
            "Aucun INSERT ne sera généré pour la table {table}.",
            file=path.name,
            table=table_name,
        )
        return "", csv_columns

    # Construction de la requete d'insertion multiple
    full_table_name  = f"{db}.{schema}.{table_name}"
    columns_joined   = ", ".join(schema_columns)
    values_block     = ",\n".join(all_rows_values)
    insert_many_sql  = (
        f"INSERT INTO {full_table_name} ({columns_joined}) VALUES\n{values_block};"
    )

    logger.debug(
        "Requête INSERT générée pour {table} : {count} lignes.",
        table=table_name,
        count=len(all_rows_values),
    )
    
    # # Ajout du warehouse et du schéma dans le SQL pour éviter les erreurs de contexte
    # insert_many_sql = f"USE WAREHOUSE COMPUTE_WH;\nUSE SCHEMA {db}.{schema};\n" + insert_many_sql
    
    return insert_many_sql, csv_columns

def load_schemas(schemas_path: Path) -> dict:
    """Charge le fichier schemas.json contenant les schémas des tables STG

    Args:
        schemas_path (Path): chemin absolu vers le fichier JSON de schémas.

    Returns:
        dict: dictionnaire {NOM_TABLE: {"database": ..., "schema": ..., "columns": [...]}}

    Raises:
        FileNotFoundError: si le fichier schemas.json est introuvable.
        json.JSONDecodeError: si le contenu du fichier est invalide.
    """
    if not schemas_path.exists():
        logger.error(
            "Fichier de schémas introuvable : {path}", path=schemas_path
        )
        raise FileNotFoundError(
            f"Le fichier de schémas est introuvable : {schemas_path}"
        )

    with open(schemas_path, mode="r", encoding="utf-8") as f:
        schemas = json.load(f)

    # Filtrer la clé de commentaire éventuelle
    schemas = {k: v for k, v in schemas.items() if not k.startswith("_")}

    logger.debug(
        "Schémas chargés depuis {path} : {tables}",
        path=schemas_path,
        tables=list(schemas.keys()),
    )
    return schemas

def extract_table_name(file_name: str) -> str:
    """Déduit le nom de la table STG à partir du nom de fichier.

    le nom de fichier suit le format NOM_TABLE_YYYYMMDD.txt,
    par exemple CHAMBRE_20260430.txt -> NOM_TABLE = CHAMBRE.
    
    Args:
        file_name (str): nom du fichier (sans chemin).

    Returns:
        str: nom de la table STG en majuscules.
    """
    return file_name.split("_")[0].upper()


def ingest_data(data_path: str, day_folder: str) -> None:
    """Ingère les données à partir d'un dossier quotidien spécifique.
    
    Pour chaque fichier du dossier :
      1. Extraction du nom de table depuis le nom de fichier.
      2. Vérification que la table est connue dans schemas.json.
      3. Lecture du fichier et génération de la requête INSERT.
      4. Validation des colonnes CSV vs schéma (erreur bloquante si mismatch).
      5. Ingestion : DELETE FROM + INSERT INTO dans Snowflake.

    Params:
        day_folder (str): Le nom ou le chemin du dossier à ingérer (ex: "BDD_HOSPITAL_20260430").
    """
    complete_folder_path = data_path / Path(day_folder)
    logger.info(
        "Démarrage de l'ingestion pour le dossier {folder}", folder=complete_folder_path)

    # Vérification de l'existence du dossier d'ingestion
    if not complete_folder_path.exists() or not complete_folder_path.is_dir():
        logger.error(
            "Le dossier d'ingestion est introuvable ou n'est pas un dossier : {folder}", folder=complete_folder_path)
        raise FileNotFoundError(
            f"Le dossier {complete_folder_path} est introuvable ou invalide.")
        
    # Chargement des schémas de tables depuis le fichier JSON
    schemas = load_schemas(SCHEMAS_PATH)

    # On liste les fichiers à traiter 
    files_in_folder = [f for f in complete_folder_path.iterdir() if f.is_file()]
    logger.info(
        "{count} fichier(s) trouvé(s) dans le dossier {folder}.",
        count=len(files_in_folder),
        folder=complete_folder_path,
    )

    if not files_in_folder:
        logger.warning(
            "Le dossier {folder} est vide. Aucune ingestion effectuée.",
            folder=complete_folder_path,
        )
        return
    
    # Connexion à Snowflake
    sf = SFConnector()

    # Traitement fichier par fichier 
    success_count = 0
    skipped_count = 0
    error_count   = 0

    for file_path in files_in_folder:
        file_name  = file_path.name
        table_name = extract_table_name(file_name)

        logger.info(
            "Traitement du fichier {file} -> table {table}",
            file=file_name,
            table=table_name,
        )
        
        # Vérification que la table est définie dans le schéma
        if table_name not in schemas:
            logger.warning(
                "Table '{table}' inconnue dans schemas.json. "
                "Fichier {file} ignoré. Tables connues : {known}",
                table=table_name,
                file=file_name,
                known=list(schemas.keys()),
            )
            skipped_count += 1
            continue

        table_schema   = schemas[table_name]
        schema_columns = table_schema["columns"]
        db             = table_schema.get("database", "STG")
        schema         = table_schema.get("schema", "PUBLIC")
        full_table     = f"{db}.{schema}.{table_name}"

        
        try:
            # Lecture du fichier et génération du SQL
            insert_sql, csv_columns = get_sql_from_file(
                path=file_path,
                table_name=table_name,
                schema_columns=schema_columns,
                db=db,
                schema=schema,
            )

            # Validation des colonnes CSV vs schéma (lève ValueError si mismatch)
            sf.validate_columns(
                csv_columns=csv_columns,
                schema_columns=schema_columns,
                table_name=table_name,
            )

            # On vide la table STG avant d'insérer
            sf.delete_table(full_table_name=full_table)

            # Insertion des données (si des lignes existent)
            sf.insert_rows_raw(full_table_name=full_table, insert_sql=insert_sql)

            logger.info(
                "Ingestion réussie pour la table {table} (fichier : {file}).",
                table=full_table,
                file=file_name,
            )
            success_count += 1

        except ValueError as e:
            # Erreur de validation de schéma : bloquant pour ce fichier, on continue
            logger.error(
                "Erreur de validation pour {file} -> table {table} : {error}",
                file=file_name,
                table=table_name,
                error=e,
            )
            error_count += 1

        except FileNotFoundError as e:
            logger.error(
                "Fichier introuvable lors du traitement de {file} : {error}",
                file=file_name,
                error=e,
            )
            error_count += 1

        except Exception as e:
            logger.error(
                "Erreur inattendue lors de l'ingestion de {file} -> {table} : {error}",
                file=file_name,
                table=table_name,
                error=e,
            )
            error_count += 1

    # Fermeture explicite de la connexion (Malgré le constructeur ça pose des souci de connexion ouverte je crois ? )
    sf.close()

    # Résumé de l'ingestion
    logger.info(
        "----Ingestion terminée : Succès -> {success} | Ignorés : {skipped} | Erreurs : {errors} ----",
        success=success_count,
        skipped=skipped_count,
        errors=error_count,
    )

    if error_count > 0:
        logger.warning(
            "{errors} fichier ont échoué lors de l'ingestion. "
            "Détail dans les logs",
            errors=error_count,
        )
        
    return

if __name__ == "__main__":
    # test rapide
    data_path = "./Inputs_Projets_NF26_AI07/Data Hospital"
    day_folder = "BDD_HOSPITAL_20260430"
    ingest_data(data_path, day_folder)
    # tente de se connecter à snowflake pour vérifier la connexion et le logging
    # sf = SFConnector()
    # sf.close()