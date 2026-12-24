"""RF-76 a RF-80, RF-82: planes, compra simulada y vencimiento.

Necesita PostgreSQL: DATABASE_URL apunta a una base cuyo nombre contenga "pruebas".
"""

import os
import re
from datetime import timedelta

import boto3
import psycopg
import pytest
from app import main
from fastapi import HTTPException
from fastapi.testclient import TestClient
from moto import mock_aws

assert "pruebas" in os.environ.get("DATABASE_URL", ""), "Las pruebas borran datos: usa una base de pruebas"
api = TestClient(main.app, headers={"X-Ayni-Clave": "clave-de-prueba"})
DATOS = {"institucion": "I. E. P. Los Ángeles", "administrador": "Carlos Medina", "correo": "Direccion@Angeles.edu.pe", "acepto": True}
PEDIDO = DATOS | {"plan": "academico", "comprobante": "FACTURA", "ruc": "20123456789"}


@pytest.fixture(autouse=True)
def entorno(monkeypatch):
    with main._conexion() as c:
        c.execute("TRUNCATE evento, invitacion, compra, colegio, solicitud RESTART IDENTITY CASCADE")
    main.correos, main.llamadas, main.enviar_real = [], [], getattr(main, "enviar_real", main._enviar)
    monkeypatch.setattr(main, "_enviar", lambda para, asunto, texto: main.correos.append((para, asunto, texto)) or True)
    monkeypatch.setattr(main, "_academico", lambda m, ruta, **kw: main.llamadas.append((m, ruta, kw)) or {})


def token():
    return re.search(r"token=(\S+)", main.correos[-1][2])[1]


def activar(t=None):
    return api.post("/v1/invitaciones/activar", json={"token": t or token(), "contrasena": "una-clave-larga-1"})


def pagado(**cambios):
    clave = api.post("/v1/compras", json=PEDIDO | cambios).json()["clave"]
    return clave, api.post(f"/v1/compras/{clave}/pago-simulado", json={"resultado": "aprobado"}).json()


def mover(codigo, dias):
    """Deja el vencimiento a tantos días de hoy (negativo = ya venció)"""
    with main._conexion() as c:
        c.execute("UPDATE colegio SET vence_en = now() + %s WHERE codigo = %s", (timedelta(days=dias), codigo))


def test_planes_de_la_propuesta():
    p = {x["codigo"]: (float(x["precio"]), x["estudiantes"], float(x["gb"]), x["predicciones"]) for x in api.get("/v1/planes").json()["planes"]}
    assert p["esencial"] == (199, 120, 5, 600) and p["academico"] == (449, 600, 20, 3000) and p["institucional"] == (899, 1200, 60, 6000)


def test_sigue_atendiendo_si_la_base_se_reinicia():
    api.get("/v1/planes")
    with psycopg.connect(os.environ["DATABASE_URL"]) as c:
        c.execute("SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = current_database() AND pid <> pg_backend_pid()")
    assert api.get("/v1/planes").status_code == 200


def test_exploracion_gratis_con_enlace_de_un_solo_uso():
    assert api.post("/v1/registros", json=DATOS).status_code == 202
    assert main.correos[-1][0] == "direccion@angeles.edu.pe"
    t = token()
    r = activar(t).json()
    assert r["codigo"] == "los-angeles"
    assert main.llamadas[0][2]["json"]["contrasena"] == "una-clave-larga-1"
    assert activar(t).status_code == 410
    col = api.get("/v1/colegios/los-angeles").json()
    assert (col["estado"], col["plan"]["plan"], col["vence_en"]) == ("ACTIVO", "gratis", None)
    # El segundo registro con el mismo correo recibe la misma respuesta, pero no un enlace nuevo
    assert api.post("/v1/registros", json=DATOS).status_code == 202
    assert "token=" not in main.correos[-1][2]


def test_un_colegio_nuevo_espera_la_aprobacion(monkeypatch):
    monkeypatch.setattr(main, "APRUEBA", "dueno@ayni.pe")
    assert api.post("/v1/registros", json=DATOS).json()["por_aprobar"] is True
    para, _, texto = main.correos[-1]
    assert para == "dueno@ayni.pe" and "/aprobar?token=" in texto
    t = token()
    # El enlace de aprobación no sirve para activar, ni para pedir otro
    assert activar(t).status_code == 410 and api.post("/v1/invitaciones/ver", json={"token": t}).status_code == 410
    api.post("/v1/invitaciones/reenviar", json={"token": t})
    assert len(main.correos) == 1
    assert api.post("/v1/invitaciones/ver?aprobar=1", json={"token": t}).json()["correo"] == "direccion@angeles.edu.pe"
    primero = api.post("/v1/invitaciones/aprobar", json={"token": t}).json()["enlace"].split("token=")[1]
    r = api.post("/v1/invitaciones/aprobar", json={"token": t}).json()
    assert r["enviado"] and main.correos[-1][0] == "direccion@angeles.edu.pe"
    assert activar(primero).status_code == 410
    assert activar(r["enlace"].split("token=")[1]).status_code == 201
    assert api.post("/v1/invitaciones/aprobar", json={"token": t}).status_code == 409


def test_una_compra_tambien_espera_la_aprobacion(monkeypatch):
    monkeypatch.setattr(main, "APRUEBA", "dueno@ayni.pe")
    clave, _ = pagado()
    assert main.correos[-1][0] == "dueno@ayni.pe"
    viejo = token()
    assert api.post(f"/v1/compras/{clave}/invitacion").status_code == 202
    assert api.post("/v1/invitaciones/aprobar", json={"token": viejo}).status_code == 410
    assert api.post("/v1/invitaciones/aprobar", json={"token": token()}).status_code == 200
    assert activar().status_code == 201
    assert api.get("/v1/colegios/los-angeles").json()["plan"]["plan"] == "academico"


def test_envia_con_amazon_ses_y_avisa_si_lo_rechaza(monkeypatch):
    for k, v in {"AWS_ROL_GOOGLE": "x", "AWS_DEFAULT_REGION": "us-east-1", "MAIL_FROM": "dueno@ayni.pe"}.items():
        monkeypatch.setenv(k, v)
    with mock_aws():
        ses = boto3.client("ses")
        monkeypatch.setattr(main, "sesion", lambda: boto3)
        assert main.enviar_real("dueno@ayni.pe", "Año", "¡Hola!") is False
        ses.verify_email_identity(EmailAddress="dueno@ayni.pe")
        assert main.enviar_real("dueno@ayni.pe", "Año", "¡Hola!") is True


def test_si_el_academico_falla_el_enlace_sigue_sirviendo(monkeypatch):
    api.post("/v1/registros", json=DATOS)

    def falla(*_, **__):
        raise HTTPException(502, "caído")

    with monkeypatch.context() as m:
        m.setattr(main, "_academico", falla)
        assert activar().status_code == 502
    assert api.get("/v1/colegios/los-angeles").status_code == 404
    assert activar().status_code == 201


def test_valida_registro_y_compra():
    assert api.post("/v1/registros", json=DATOS | {"acepto": False}).status_code == 422
    assert api.post("/v1/registros", json=DATOS | {"correo": "x@y"}).status_code == 422
    assert api.post("/v1/compras", json=PEDIDO | {"ruc": "123"}).status_code == 422
    assert api.post("/v1/compras", json=PEDIDO | {"ruc": None}).status_code == 422
    assert api.post("/v1/compras", json=PEDIDO | {"plan": "gratis"}).status_code == 422


def test_compra_pendiente_rechazada_y_aprobada():
    k = api.post("/v1/compras", json=PEDIDO).json()
    assert float(k["importe"]) == 449 and k["estado"] == "CREADA"
    for resultado, estado in (("pendiente", "PENDIENTE"), ("rechazado", "RECHAZADA"), ("aprobado", "PAGADA"), ("rechazado", "PAGADA")):
        assert api.post(f"/v1/compras/{k['clave']}/pago-simulado", json={"resultado": resultado}).json()["estado"] == estado
    assert len(main.correos) == 1
    viejo = token()
    assert api.post(f"/v1/compras/{k['clave']}/invitacion").status_code == 202
    assert activar(viejo).status_code == 410
    assert activar().status_code == 201
    assert api.post(f"/v1/compras/{k['clave']}/invitacion").status_code == 409
    assert api.get("/v1/colegios/los-angeles").json()["plan"]["plan"] == "academico"
    assert api.post("/v1/compras", json=PEDIDO).status_code == 409


def test_vencimiento_renovacion_y_eliminacion():
    pagado()
    activar()
    ver = lambda: api.get("/v1/colegios/los-angeles").json()
    diario = lambda: api.post("/v1/tareas/diarias").json()
    mover("los-angeles", -1)
    assert ver()["estado"] == "VENCIDO"
    assert diario() == {"avisos": 0, "eliminados": 0}
    mover("los-angeles", -34)
    assert diario()["avisos"] == 1 and diario()["avisos"] == 0 and "7 días" in main.correos[-1][1]
    mover("los-angeles", -39.5)
    assert diario()["avisos"] == 1 and diario()["avisos"] == 0 and "1 día" in main.correos[-1][1]
    _, k = pagado(colegio="los-angeles")
    assert k["renovacion"] and ver()["estado"] == "ACTIVO"
    # Renovar antes de vencer suma al periodo vigente
    antes = ver()["vence_en"]
    pagado(colegio="los-angeles")
    assert ver()["vence_en"] > antes
    mover("los-angeles", -41)
    assert diario() == {"avisos": 0, "eliminados": 1}
    assert main.llamadas[-1][:2] == ("DELETE", "colegios/los-angeles") and ver()["estado"] == "ELIMINADO"
    assert diario()["eliminados"] == 0
    assert api.post("/v1/compras", json=PEDIDO | {"colegio": "los-angeles"}).status_code == 404


def test_pide_clave():
    assert TestClient(main.app).get("/v1/planes").status_code == 401
