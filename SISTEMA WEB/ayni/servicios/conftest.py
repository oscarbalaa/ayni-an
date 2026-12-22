# Cada servicio tiene su paquete "app": se prueba uno por vez con  pytest <servicio>
import os
import sys
from pathlib import Path

servicio = next((a.split("/")[0].split("\\")[0] for a in sys.argv[1:] if (Path(__file__).parent / a.split("/")[0].split("\\")[0] / "app").is_dir()), "ia")
sys.path[:0] = [str(Path(__file__).parent / servicio), str(Path(__file__).parent)]
os.environ["AYNI_CLAVE_INTERNA"] = "clave-de-prueba"
