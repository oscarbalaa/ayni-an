"""Dónde se guardan los archivos: una carpeta (VPS), Amazon S3 o cualquier servicio compatible con S3."""

import os
import urllib.request
from pathlib import Path


def _identidad_google() -> str:
    """Token de la cuenta de servicio de Cloud Run; AWS lo cambia por credenciales de una hora."""
    url = "http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/identity?audience=ayni-aws"
    with urllib.request.urlopen(urllib.request.Request(url, headers={"Metadata-Flavor": "Google"}), timeout=5) as r:
        return r.read().decode()


def _sesion():
    """Con AWS_ROL_GOOGLE el servicio corre en Google Cloud y entra a S3 sin claves guardadas."""
    import boto3
    from botocore.credentials import AssumeRoleWithWebIdentityCredentialFetcher, DeferredRefreshableCredentials
    from botocore.session import get_session

    rol, sesion = os.environ.get("AWS_ROL_GOOGLE"), get_session()
    if rol:
        pedir = AssumeRoleWithWebIdentityCredentialFetcher(sesion.create_client, lambda: _identidad_google(), rol)
        sesion._credentials = DeferredRefreshableCredentials(pedir.fetch_credentials, "assume-role-with-web-identity")
    return boto3.Session(botocore_session=sesion)


class Carpeta:
    def __init__(self, raiz: str):
        self.raiz = Path(raiz).resolve()
        self.raiz.mkdir(parents=True, exist_ok=True)

    def _ruta(self, clave: str) -> Path:
        ruta = (self.raiz / clave).resolve()
        if not ruta.is_relative_to(self.raiz) or ruta == self.raiz:
            raise ValueError("Ruta fuera del almacén")
        return ruta

    def guardar(self, clave: str, datos: bytes, tipo: str) -> None:
        ruta = self._ruta(clave)
        ruta.parent.mkdir(parents=True, exist_ok=True)
        temporal = ruta.with_name(ruta.name + ".tmp")
        temporal.write_bytes(datos)
        temporal.replace(ruta)

    def leer(self, clave: str) -> bytes | None:
        ruta = self._ruta(clave)
        return ruta.read_bytes() if ruta.is_file() else None

    def borrar(self, clave: str) -> None:
        self._ruta(clave).unlink(missing_ok=True)

    def listar(self, prefijo: str) -> list[tuple[str, int]]:
        base = self._ruta(prefijo.rstrip("/"))
        return [(p.relative_to(self.raiz).as_posix(), p.stat().st_size) for p in base.rglob("*") if p.is_file()] if base.is_dir() else []

    def listo(self) -> None:
        if not os.access(self.raiz, os.W_OK):
            raise RuntimeError("Sin permiso de escritura")


class S3:
    def __init__(self, bucket: str):
        from botocore.config import Config

        # Sin endpoint propio usa AWS y las credenciales del rol: no hay claves en el código
        self.bucket = bucket
        self.s3 = _sesion().client("s3", endpoint_url=os.environ.get("S3_ENDPOINT") or None, config=Config(connect_timeout=3, read_timeout=20, retries={"max_attempts": 3}))

    def guardar(self, clave: str, datos: bytes, tipo: str) -> None:
        self.s3.put_object(Bucket=self.bucket, Key=clave, Body=datos, ContentType=tipo)

    def leer(self, clave: str) -> bytes | None:
        try:
            return self.s3.get_object(Bucket=self.bucket, Key=clave)["Body"].read()
        except self.s3.exceptions.NoSuchKey:
            return None

    def borrar(self, clave: str) -> None:
        self.s3.delete_object(Bucket=self.bucket, Key=clave)

    def listar(self, prefijo: str) -> list[tuple[str, int]]:
        paginas = self.s3.get_paginator("list_objects_v2").paginate(Bucket=self.bucket, Prefix=prefijo)
        return [(o["Key"], o["Size"]) for p in paginas for o in p.get("Contents", [])]

    def listo(self) -> None:
        self.s3.head_bucket(Bucket=self.bucket)


def crear():
    bucket = os.environ.get("S3_BUCKET")
    return S3(bucket) if bucket else Carpeta(os.environ.get("AYNI_CARPETA_ARCHIVOS", "/datos"))
