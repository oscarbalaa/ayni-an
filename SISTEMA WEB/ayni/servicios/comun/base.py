"""Lo que comparten los servicios: clave interna, registro en JSON, métricas y estado."""

import hmac
import json
import logging
import os
import sys
import time
import uuid

from fastapi import FastAPI, Header, HTTPException, Request
from fastapi.responses import JSONResponse, PlainTextResponse
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest

PETICIONES = Counter("ayni_peticiones_total", "Peticiones atendidas", ["servicio", "metodo", "ruta", "estado"])
DURACION = Histogram("ayni_duracion_segundos", "Duración de las peticiones", ["servicio", "ruta"], buckets=(0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10))

registro = logging.getLogger("ayni")


class _Json(logging.Formatter):
    def format(self, r):
        d = {"severity": r.levelname, "message": r.getMessage(), "time": self.formatTime(r, "%Y-%m-%dT%H:%M:%S%z"), **getattr(r, "datos", {})}
        if r.exc_info:
            d["exception"] = self.formatException(r.exc_info)
        return json.dumps(d, ensure_ascii=False)


def clave_interna(x_ayni_clave: str = Header(default="")) -> None:
    """Solo el servicio académico conoce esta clave; el navegador nunca llega hasta aquí."""
    esperada = os.environ.get("AYNI_CLAVE_INTERNA", "")
    if not esperada or not hmac.compare_digest(x_ayni_clave.encode(), esperada.encode()):
        raise HTTPException(401, "Clave interna no válida.")


def crear_app(servicio: str, titulo: str, descripcion: str, listo=dict) -> FastAPI:
    salida = logging.StreamHandler(sys.stdout)
    salida.setFormatter(_Json())
    registro.handlers, registro.propagate = [salida], False
    registro.setLevel(logging.INFO)

    app = FastAPI(title=titulo, description=descripcion, version="1.0.0")

    @app.middleware("http")
    async def medir(peticion: Request, seguir):
        inicio, traza = time.perf_counter(), (peticion.headers.get("x-request-id") or str(uuid.uuid4()))[:64]
        try:
            r = await seguir(peticion)
        except Exception:
            registro.exception("Error no controlado", extra={"datos": {"servicio": servicio, "traza": traza}})
            r = JSONResponse({"mensaje": "Ocurrió un error inesperado."}, 500)
        segundos = time.perf_counter() - inicio
        ruta = getattr(peticion.scope.get("route"), "path", "desconocida")
        if ruta not in ("/salud", "/metricas"):
            PETICIONES.labels(servicio, peticion.method, ruta, r.status_code).inc()
            DURACION.labels(servicio, ruta).observe(segundos)
            registro.info("peticion", extra={"datos": {"servicio": servicio, "traza": traza, "metodo": peticion.method, "ruta": ruta, "estado": r.status_code, "ms": round(segundos * 1000, 1)}})
        r.headers["X-Request-ID"] = traza
        return r

    @app.exception_handler(HTTPException)
    async def error(_, e: HTTPException):
        return JSONResponse({"mensaje": e.detail}, e.status_code)

    @app.get("/salud", tags=["operación"], summary="Estado del servicio")
    def salud():
        try:
            return {"estado": "ok", "servicio": servicio, **listo()}
        except Exception as e:
            registro.error("Servicio no listo", extra={"datos": {"servicio": servicio, "error": type(e).__name__}})
            return JSONResponse({"estado": "error", "servicio": servicio}, 503)

    @app.get("/metricas", tags=["operación"], summary="Métricas en formato Prometheus", response_class=PlainTextResponse)
    def metricas():
        return PlainTextResponse(generate_latest(), media_type=CONTENT_TYPE_LATEST)

    return app
