from datetime import datetime
from pathlib import Path

from loguru import logger

def setup_logger(script_name: str, log_dir: Path = None) -> int:
    if log_dir is None:
        log_dir = Path(__file__).resolve().parent.parent.joinpath("logs", "ingestion")
    log_dir.mkdir(exist_ok=True, parents=True)
    log_file = log_dir.joinpath(f"log_{script_name}_{datetime.now().strftime('%Y%m%d_%H%M%S')}.log")
    return logger.add(log_file)