"""Servicio de archivos: entregas, material de apoyo y logos de cada colegio, fuera de la base de datos."""

import os
import re

from fastapi import Depends, HTTPException, Request, Response

from app import almacen as almacenes
from comun.base import clave_interna, crear_app

LIMITE = int(os.environ.get("AYNI_ARCHIVO_MAX_MB", "10")) * 1024 * 1024
COLEGIO = re.compile(r"[a-z0-9_]{1,60}")
CLAVE = re.compile(r"[A-Za-z0-9_-]+(/[A-Za-z0-9_-]+)*(\.[A-Za-z0-9]{1,8})?")

almacen = almacenes.crear()


def _listo():
    almacen.listo()
    return {"almacen": type(almacen).__name__.lower()}


app = crear_app("archivos", "AYNI · Servicio de archivos", "Guarda y entrega archivos en una carpeta (VPS) o en Amazon S3 (Cloud). Los permisos los revisa antes el servicio académico.", _listo)


def _clave(colegio: str, clave: str) -> str:
    if not COLEGIO.fullmatch(colegio) or not CLAVE.fullmatch(clave) or len(clave) > 200:
        raise HTTPException(422, "Nombre de archivo no válido.")
    return f"{colegio}/{clave}"


@app.put("/v1/archivos/{colegio}/{clave:path}", tags=["archivos"], summary="Guardar un archivo", status_code=201, dependencies=[Depends(clave_interna)])
async def guardar(colegio: str, clave: str, peticion: Request):
    destino = _clave(colegio, clave)
    datos = bytearray()
    async for parte in peticion.stream():
        datos += parte
        if len(datos) > LIMITE:
            raise HTTPException(413, "El archivo supera el tamaño permitido.")
    await _en_hilo(almacen.guardar, destino, bytes(datos), peticion.headers.get("content-type", "application/octet-stream"))
    return {"clave": clave, "bytes": len(datos)}


@app.get("/v1/archivos/{colegio}/{clave:path}", tags=["archivos"], summary="Descargar un archivo", dependencies=[Depends(clave_interna)])
def leer(colegio: str, clave: str):
    datos = almacen.leer(_clave(colegio, clave))
    if datos is None:
        raise HTTPException(404, "El archivo no existe.")
    return Response(datos, media_type="application/octet-stream", headers={"X-Content-Type-Options": "nosniff"})


@app.delete("/v1/archivos/{colegio}/{clave:path}", tags=["archivos"], summary="Borrar un archivo", status_code=204, dependencies=[Depends(clave_interna)])
def borrar(colegio: str, clave: str):
    almacen.borrar(_clave(colegio, clave))


@app.get("/v1/uso/{colegio}", tags=["archivos"], summary="Espacio usado por un colegio", dependencies=[Depends(clave_interna)])
def uso(colegio: str):
    lista = almacen.listar(_colegio(colegio))
    return {"archivos": len(lista), "bytes": sum(b for _, b in lista)}


@app.delete("/v1/colegios/{colegio}", tags=["archivos"], summary="Borrar todos los archivos de un colegio", dependencies=[Depends(clave_interna)])
def borrar_colegio(colegio: str):
    lista = almacen.listar(_colegio(colegio))
    for clave, _ in lista:
        almacen.borrar(clave)
    return {"borrados": len(lista)}


def _colegio(colegio: str) -> str:
    # La barra final evita que "abc" alcance también a "abcd"
    if not COLEGIO.fullmatch(colegio):
        raise HTTPException(422, "Colegio no válido.")
    return f"{colegio}/"


async def _en_hilo(funcion, *args):
    from starlette.concurrency import run_in_threadpool

    return await run_in_threadpool(funcion, *args)
