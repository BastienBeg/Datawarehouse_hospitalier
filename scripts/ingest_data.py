from pathlib import Path
import csv

DATA_PATH = Path("./Inputs_Projets_NF26_AI07/Data Hospital")
DAY_FOLDERS = [f.name for f in DATA_PATH.iterdir() if f.is_dir()]


def get_sql_from_file(path: Path, table_name: str, sep: str = ";") -> str:
    """Génère dynamiquement une unique requête INSERT INTO (Insert Many)
    à partir d'un fichier CSV/TXT.

    Params:
        path (Path): chemin d'accès du fichier à lire
        table_name (str): nom de la table SQL qui sera utilisée comme cible d'INSERT.
        sep (str): séparateur du fichier (par défaut ";").
    """
    if not path.exists():
        raise FileNotFoundError(f"Le fichier {path} est introuvable.")
    if not path.is_file():
        raise FileNotFoundError(
            f"Le chemin fourni ne correspond pas à un fichier.")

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


def ingest_data(day_folder: str):
    """Ingère les données à partir d'un dossier quotidien spécifique.

    Params:
        day_folder (str): Le nom ou le chemin du dossier à ingérer (ex: "BDD_HOSPITAL_20260430").
    """
    complete_folder_path = DATA_PATH / Path(day_folder)
    files_sub_path = [
        f.name for f in complete_folder_path.iterdir() if f.is_file()]
    all_sql_requests: list[str] = []
    for file_name in files_sub_path:
        all_sql_requests.append(get_sql_from_file(complete_folder_path / Path(file_name),
                                                  table_name=file_name.split("_")[0]))
    print(all_sql_requests)

    return


ingest_data(DAY_FOLDERS[0])
