"""Prueba de carga y latencia de AYNI, sin instalar nada (solo Python 3).

    AYNI_SECRETO_E2E=... python scripts/pruebas/carga.py http://localhost:5173 --usuario cmedina --clave 'Ayni#2026' [--colegio iesmp]

Cada operación se mide con 1, 5, 10 y 20 usuarios a la vez durante los segundos indicados. Solo lee datos.
Antes hay que subir AYNI_LIMITE_API y AYNI_LIMITE_API_IP: si no, el límite de peticiones responde 429 y se cuenta como error.
Escribe reportes/carga/<nombre>.csv y .json con cada resultado y el entorno.
"""

import argparse
import csv
import http.client
import json
import os
import platform
import threading
import time
from datetime import datetime, timedelta, timezone
from pathlib import Path
from urllib.parse import urlsplit

p = argparse.ArgumentParser()
p.add_argument("url")
p.add_argument("--usuario", default="cmedina")
p.add_argument("--clave", default="Ayni#2026")
p.add_argument("--colegio")
p.add_argument("--nombre", default="carga")
p.add_argument("--segundos", type=float, default=4)
p.add_argument("--usuarios", default="1,5,10,20")
p.add_argument("--salida", default="reportes/carga")
a = p.parse_args()

u = urlsplit(a.url)
BASE = u.path.rstrip("/")
CAB = {"Accept": "application/json", "User-Agent": "ayni-carga", "Connection": "keep-alive"} | ({"X-Colegio": a.colegio} if a.colegio else {})


def conectar():
    return (http.client.HTTPSConnection if u.scheme == "https" else http.client.HTTPConnection)(u.hostname, u.port, timeout=30)


def pedir(c, metodo, ruta, cab, cuerpo=None):
    c.request(metodo, BASE + ruta, cuerpo, cab)
    r = c.getresponse()
    return r.status, r.read()


estado, texto = pedir(conectar(), "POST", "/api/v1/auth/ingresar", CAB | {"Content-Type": "application/json", "X-Ayni-E2E": os.environ.get("AYNI_SECRETO_E2E", "")},
                      json.dumps({"acceso": "admin", "usuario": a.usuario, "contrasena": a.clave}))
if estado != 200:
    raise SystemExit(f"No se pudo ingresar ({estado}): {texto.decode()[:300]}")
CON = CAB | {"Authorization": "Bearer " + json.loads(texto)["token"]}

OPERACIONES = [
    ("Portada (React)", "/", CAB),
    ("Estado del servicio y la base", "/api/v1/health", CAB),
    ("Inicio del administrador", "/api/v1/admin/inicio", CON),
    ("Lista de estudiantes", "/api/v1/admin/estudiantes?pagina=1", CON),
    ("Alertas con factores", "/api/v1/admin/alertas", CON),
]


def percentil(v, q):
    return v[min(len(v) - 1, round(q * (len(v) - 1)))]


def medir(ruta, cab, usuarios):
    tiempos, errores, candado = [], [0], threading.Lock()
    fin = time.perf_counter() + a.segundos

    def usuario():
        c, mios, malos = conectar(), [], 0
        while time.perf_counter() < fin:
            t = time.perf_counter()
            try:
                e, _ = pedir(c, "GET", ruta, cab)
                malos += e >= 400
            except (OSError, http.client.HTTPException):
                malos += 1
                c.close()
                c = conectar()
            mios.append((time.perf_counter() - t) * 1000)
        with candado:
            tiempos.extend(mios)
            errores[0] += malos

    inicio = time.perf_counter()
    hilos = [threading.Thread(target=usuario) for _ in range(usuarios)]
    [h.start() for h in hilos]
    [h.join() for h in hilos]
    tiempos.sort()
    n = len(tiempos)
    return {"usuarios": usuarios, "peticiones": n, "errores": errores[0], "por_segundo": round(n / (time.perf_counter() - inicio), 1),
            "p50_ms": round(percentil(tiempos, 0.5), 1), "p95_ms": round(percentil(tiempos, 0.95), 1), "p99_ms": round(percentil(tiempos, 0.99), 1), "max_ms": round(tiempos[-1], 1)}


# Primera visita aparte: evita medir el arranque
for _, ruta, cab in OPERACIONES:
    pedir(conectar(), "GET", ruta, cab)

filas = []
print(f"{'operación':32}{'usuarios':>9}{'pet.':>7}{'err.':>6}{'pet/s':>8}{'p50':>8}{'p95':>8}{'p99':>8}")
for nombre, ruta, cab in OPERACIONES:
    for n in map(int, a.usuarios.split(",")):
        f = {"operacion": nombre, **medir(ruta, cab, n)}
        filas.append(f)
        print(f"{nombre:32}{n:>9}{f['peticiones']:>7}{f['errores']:>6}{f['por_segundo']:>8}{f['p50_ms']:>8}{f['p95_ms']:>8}{f['p99_ms']:>8}", flush=True)

salida = Path(a.salida)
salida.mkdir(parents=True, exist_ok=True)
with open(salida / f"{a.nombre}.csv", "w", newline="", encoding="utf-8") as archivo:
    w = csv.DictWriter(archivo, filas[0])
    w.writeheader()
    w.writerows(filas)
entorno = {"fecha": datetime.now(timezone(timedelta(hours=-5))).isoformat(timespec="seconds"), "url": a.url, "segundos_por_medicion": a.segundos, "cliente": platform.platform(), "nucleos_cliente": os.cpu_count()}
(salida / f"{a.nombre}.json").write_text(json.dumps({"entorno": entorno, "resultados": filas}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
