import dotenv
from loguru import logger
from pathlib import Path
import argparse
import os

from scripts.connectors import get_connector
from scripts.install_sid import install_sid
from scripts.ingest_data import ingest_data
from scripts.log_init import setup_logger

# Charge les variables environnement automatiquement
dotenv.load_dotenv(override=True)

setup_logger("ingestion")

def main() -> None:
    """
    Point d'entrée du programme

    python main.py -l {log_level} -S

    Par défaut :
        - data_path = ./Inputs_Projets_NF26_AI07/Data Hospital
        - log_level = INFO
        - run_install_sid = False
        
    Le data_path est maintenant géré par la variable d'environnement INPUTS_DIR
    """

    parser = argparse.ArgumentParser()

    parser.add_argument(
        "-l",
        "--log-level",
        help="Niveau de log. 'INFO' par défaut. Options possibles : ['DEBUG', 'INFO', 'ERROR', 'CRITICAL']",
        default="INFO"
    )
    parser.add_argument(
        "-S",
        "--install_sid",
        help="Indiquer s'il faut exécuter la fonction 'install_sid'.",
        action="store_true"
    )

    args = parser.parse_args()
    
    data_path = Path(os.getenv("INPUTS_DIR") or "./Inputs_Projets_NF26_AI07/Data Hospital/")

    with get_connector() as connector:
        if args.install_sid:
            logger.info("Exécution de install_sid.py")
            install_sid(connector)
        else:
            logger.info("La fonction install_sid.py n'a pas été exécutée")
        
        try:
            day_folders = [f.name for f in data_path.iterdir() if f.is_dir()]
            if not day_folders:
                logger.error("Aucun dossier quotidien trouvé dans %s", data_path)
                raise FileNotFoundError(f"Aucun dossier quotidien trouvé dans {data_path}.")

            # Ingestion
            for folder in day_folders:
                ingest_data(connector, data_path.joinpath(folder))
            
        except Exception as exc:
            logger.exception("Erreur lors de l'ingestion des données : {error}", error=exc)
            raise
        

if __name__ == "__main__":
    main()
