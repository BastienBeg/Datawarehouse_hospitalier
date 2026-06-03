from datetime import datetime
from pathlib import Path
import csv
import argparse
import sys
from loguru import logger

def get_sql_from_file(path: Path, table_name: str, sep: str = ";") -> str:
    """Génère dynamiquement une unique requête INSERT INTO (Insert Many)
    à partir d'un fichier CSV/TXT.

    Params:
        path (Path): chemin d'accès du fichier à lire
        table_name (str): nom de la table SQL qui sera utilisée comme cible d'INSERT.
        sep (str): séparateur du fichier (par défaut ";").
    """
    if not path.exists():
        logger.error("Fichier introuvable : {path}", path=path)
        raise FileNotFoundError(f"Le fichier {path} est introuvable.")
    if not path.is_file():
        logger.error("Le chemin n'est pas un fichier : {path}", path=path)
        raise FileNotFoundError(
            f"Le chemin fourni ne correspond pas à un fichier.")

    logger.debug("Lecture du fichier {path} pour la table {table_name}", path=path, table_name=table_name)
    all_rows_values: list[str] = []

    with open(path, mode="r", encoding="utf-8") as file:
        reader = csv.reader(file, delimiter=sep)

        headers = next(reader)
        headers = [h.strip() for h in headers if h.strip()]
        columns_joined = ", ".join(headers)

        for row in reader:
            if not row or all(val.strip() == "" for val in row):
                continue

            cleaned_values: list[str] = []
            for val in row:
                val_clean = val.strip().replace("'", "''")
                cleaned_values.append(f"'{val_clean}'")

            row_values_joined = ", ".join(cleaned_values)
            all_rows_values.append(f"({row_values_joined})")

    if not all_rows_values:
        return ""

    values_block = ",\n".join(all_rows_values)

    insert_many_sql = f"INSERT INTO STG.PUBLIC.{table_name} ({columns_joined}) VALUES\n{values_block};"

    return insert_many_sql


def ingest_data(data_path: str, day_folder: str):
    """Ingère les données à partir d'un dossier quotidien spécifique.

    Params:
        day_folder (str): Le nom ou le chemin du dossier à ingérer (ex: "BDD_HOSPITAL_20260430").
    """
    complete_folder_path = data_path / Path(day_folder)
    logger.info("Démarrage de l'ingestion pour le dossier {folder}", folder=complete_folder_path)

    if not complete_folder_path.exists() or not complete_folder_path.is_dir():
        logger.error("Le dossier d'ingestion est introuvable ou n'est pas un dossier : {folder}", folder=complete_folder_path)
        raise FileNotFoundError(f"Le dossier {complete_folder_path} est introuvable ou invalide.")

    files_sub_path = [f.name for f in complete_folder_path.iterdir() if f.is_file()]
    logger.info("{count} fichiers trouvés dans le dossier {folder}", count=len(files_sub_path), folder=complete_folder_path)

    all_sql_requests: list[str] = []
    for file_name in files_sub_path:
        table_name = file_name.split("_")[0]
        logger.debug("Génération de SQL pour le fichier {file} vers la table {table}", file=file_name, table=table_name)
        all_sql_requests.append(get_sql_from_file(complete_folder_path / Path(file_name), table_name=table_name))

    logger.info("Fin de la génération SQL. Total des requêtes : {count}", count=len(all_sql_requests))
    logger.debug("Requêtes SQL générées : {requests}", requests=all_sql_requests)

    return

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("-D", "--data-path", help="Chemin de la base de données. Le chemin doit être celui du dossier 'Data Hospital'.", default="./Inputs_Projets_NF26_AI07/Data Hospital")
    parser.add_argument("-l", "--log-level", help="Niveau de log. 'INFO' par défaut. Options possibles : ['DEBUG', 'INFO', 'ERROR', 'CRITICAL']", default="INFO")

    args = parser.parse_args()

    LOG_DIR = Path(__file__).resolve().parent.parent / "logs"
    LOG_DIR.mkdir(exist_ok=True)
    LOG_FILE = LOG_DIR / f"ingest_{datetime.now().strftime('%Y%m%d_%H%M%S')}.log"

    logger.remove()
    logger.add(sys.stderr, level=args.log_level)
    logger.add(LOG_FILE)

    DATA_PATH = Path(args.data_path)
    try:
        DAY_FOLDERS = [f.name for f in DATA_PATH.iterdir() if f.is_dir()]
        if not DAY_FOLDERS:
            logger.error("Aucun dossier quotidien trouvé dans {data_path}", data_path=DATA_PATH)
            raise FileNotFoundError(f"Aucun dossier quotidien trouvé dans {DATA_PATH}.")

        ingest_data(DATA_PATH, DAY_FOLDERS[0])
    except Exception as exc:
        logger.exception("Erreur lors de l'ingestion des données : {error}", error=exc)
        raise
