import dotenv
from loguru import logger
from datetime import datetime
from pathlib import Path
import argparse

from scripts.utils import SFConnector
from scripts.install_sid import install_sid
from scripts.ingest_data import ingest_data

# Charge les variables environnement automatiquement
dotenv.load_dotenv(override=True)

# Configuration du logging
LOG_DIR = Path(__file__).resolve().parent.joinpath("logs")
LOG_DIR.mkdir(exist_ok=True, parents=True)
LOG_FILE = LOG_DIR.joinpath(f"log_{datetime.now().strftime('%Y%m%d_%H%M%S')}.log")

# On sauvegarde le fichier de log
logger.add(LOG_FILE)

def main() -> None:
    """
    Point d'entrée du programme
    
    python main.py -D {data_path} -l {log_level} -S
    
    Par défaut :
        - data_path = ./Inputs_Projets_NF26_AI07/Data Hospital
        - log_level = INFO
        - run_install_sid = False
    """
    
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "-D", 
        "--data-path", 
        help="Chemin de la base de données. Le chemin doit être celui du dossier 'Data Hospital'.",
        default="./Inputs_Projets_NF26_AI07/Data Hospital"
    )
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
    
    connector = SFConnector()
    if args.install_sid:
        logger.info("Exécution de install_sid.py")
        install_sid(connector)
    else:
        logger.info("La fonction install_sid.py n'a pas été exécutée")
        
        
    data_path = Path(args.data_path)
    try:
        day_folders = [f.name for f in data_path.iterdir() if f.is_dir()]
        if not day_folders:
            logger.error("Aucun dossier quotidien trouvé dans %s", data_path)
            raise FileNotFoundError(f"Aucun dossier quotidien trouvé dans {data_path}.")

        # Ingestion du premier jour
        ingest_data(data_path.joinpath(day_folders[0]))
        
    except Exception as exc:
        logger.exception("Erreur lors de l'ingestion des données : {error}", error=exc)
        raise
    
    connector.close()
    

if __name__ == "__main__":
    main()