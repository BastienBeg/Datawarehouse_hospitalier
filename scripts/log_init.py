from datetime import datetime
from pathlib import Path

from loguru import logger


LOG_DIR = Path(__file__).resolve().parent.parent.joinpath("logs")
LOG_DIR.mkdir(exist_ok=True, parents=True)
LOG_FILE = LOG_DIR.joinpath(f"log_{datetime.now().strftime('%Y%m%d_%H%M%S')}.log")

# On sauvegarde le fichier de log
logger.add(LOG_FILE)