"""RF-81 y RF-82: guardar, medir y borrar archivos por colegio."""

import os

import boto3
import pytest
from app import almacen as almacenes
from app import main
from comun import aws
from fastapi.testclient import TestClient
from moto import mock_aws

api = TestClient(main.app, headers={"X-Ayni-Clave": "clave-de-prueba"})


@pytest.fixture(params=["carpeta", "s3"], autouse=True)
def almacen(request, tmp_path, monkeypatch):
    if request.param == "carpeta":
        monkeypatch.setattr(main, "almacen", almacenes.Carpeta(str(tmp_path)))
        yield
        return
    for k in ("AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY"):
        monkeypatch.setenv(k, "prueba")
    monkeypatch.setenv("AWS_DEFAULT_REGION", "us-east-1")
    with mock_aws():
        boto3.client("s3").create_bucket(Bucket="ayni")
        monkeypatch.setattr(main, "almacen", almacenes.S3("ayni"))
        yield


def test_guarda_lee_mide_y_borra():
    assert api.put("/v1/archivos/c_uno/logos/a.png", content=b"12345").status_code == 201
    api.put("/v1/archivos/c_uno2/logos/b.png", content=b"otro")
    assert api.get("/v1/archivos/c_uno/logos/a.png").content == b"12345"
    assert api.get("/v1/uso/c_uno").json() == {"archivos": 1, "bytes": 5}
    assert api.delete("/v1/archivos/c_uno/logos/a.png").status_code == 204
    assert api.get("/v1/archivos/c_uno/logos/a.png").status_code == 404


def test_desde_google_entra_a_s3_con_el_rol(monkeypatch):
    pedidos = []
    monkeypatch.setattr(aws, "identidad_google", lambda: pedidos.append(1) or "token-de-google")
    monkeypatch.setenv("AWS_ROL_GOOGLE", "arn:aws:iam::123456789012:role/ayni-archivos-google")
    monkeypatch.setenv("AWS_DEFAULT_REGION", "us-east-1")
    # moto pone claves falsas al entrar y las retira al salir: se quitan solo dentro
    with mock_aws(), monkeypatch.context() as m:
        m.delenv("AWS_ACCESS_KEY_ID", raising=False)
        m.delenv("AWS_SECRET_ACCESS_KEY", raising=False)
        s3 = almacenes.S3("desde-google")
        s3.s3.create_bucket(Bucket="desde-google")
        s3.guardar("c_uno/a.pdf", b"1", "application/pdf")
        assert s3.leer("c_uno/a.pdf") == b"1" and pedidos == [1]


def test_borrar_un_colegio_no_toca_a_otro_con_nombre_parecido():
    api.put("/v1/archivos/c_uno/a.pdf", content=b"1")
    api.put("/v1/archivos/c_uno2/a.pdf", content=b"2")
    assert api.delete("/v1/colegios/c_uno").json() == {"borrados": 1}
    assert api.get("/v1/archivos/c_uno2/a.pdf").content == b"2"


@pytest.mark.parametrize("ruta", ["c_uno/..%2Fc_dos/a.pdf", "c_uno/%2Fetc%2Fpasswd", "C-UNO/a.pdf", "c_uno/a.pdf.", "c_uno/a%00.pdf"])
def test_rechaza_rutas_peligrosas(ruta):
    assert api.put(f"/v1/archivos/{ruta}", content=b"x").status_code in (404, 422)


def test_limite_y_clave():
    assert api.put("/v1/archivos/c_uno/a.pdf", content=b"0" * (main.LIMITE + 1)).status_code == 413
    assert TestClient(main.app).get("/v1/archivos/c_uno/a.pdf").status_code == 401
    assert os.environ["AYNI_CLAVE_INTERNA"] not in api.get("/salud").text
