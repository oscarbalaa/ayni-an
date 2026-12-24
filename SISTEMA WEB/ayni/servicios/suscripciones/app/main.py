"""Servicio de suscripciones (solo Cloud): planes, exploración gratis, compras con pago simulado, vencimiento y borrado."""

import hashlib
import json
import os
import re
import secrets
import smtplib
import unicodedata
from datetime import UTC, datetime, timedelta, timezone
from email.message import EmailMessage
from pathlib import Path
from typing import Annotated, Literal
from uuid import UUID

import httpx
from botocore.exceptions import BotoCoreError, ClientError
from fastapi import Depends, HTTPException
from psycopg.rows import dict_row
from psycopg.types.json import Jsonb
from psycopg_pool import ConnectionPool
from pydantic import BaseModel, Field, StringConstraints, model_validator

from comun.aws import sesion
from comun.base import clave_interna, crear_app, registro

LIMA = timezone(timedelta(hours=-5))
GRACIA = timedelta(days=40)
PERIODO = timedelta(days=30)
INVITACION = timedelta(hours=24)
APROBACION = timedelta(days=15)
PORTAL = os.environ.get("AYNI_URL_PUBLICA", "http://localhost:5173").rstrip("/")
# Quién acepta a los colegios nuevos. Vacío: se activan solos con el enlace de su correo
APRUEBA = os.environ.get("AYNI_CORREO_APROBACION", "")
ACADEMICO = os.environ.get("AYNI_URL_ACADEMICO", "http://academico").rstrip("/")

bd = ConnectionPool(os.environ.get("DATABASE_URL", ""), min_size=0, max_size=5, open=False, check=ConnectionPool.check_connection, kwargs={"row_factory": dict_row, "options": "-c search_path=plataforma"})


def _conexion():
    if bd.closed:
        bd.open()
        with bd.connection() as c:
            # Dos copias que arrancan a la vez no deben crear las tablas al mismo tiempo
            c.execute("SELECT pg_advisory_xact_lock(712026)")
            c.execute(Path(__file__).with_name("bd.sql").read_text(encoding="utf-8"))
    return bd.connection()


def _listo():
    with _conexion() as c:
        c.execute("SELECT 1")
    return {}


app = crear_app("suscripciones", "AYNI · Servicio de suscripciones", "Planes Cloud y ciclo de vida de cada colegio. El pago es una simulación académica: no procesa tarjetas.", _listo)
privado = [Depends(clave_interna)]

Texto = Annotated[str, StringConstraints(strip_whitespace=True, min_length=3, max_length=120)]
Institucion = Annotated[str, StringConstraints(strip_whitespace=True, min_length=3, max_length=150)]
Correo = Annotated[str, StringConstraints(strip_whitespace=True, to_lower=True, max_length=60, pattern=r"^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$")]
PlanPago = Literal["esencial", "academico", "institucional"]


class Registro(BaseModel):
    institucion: Institucion
    administrador: Texto
    correo: Correo
    acepto: Literal[True]


class Compra(BaseModel):
    plan: PlanPago
    institucion: Institucion
    administrador: Texto
    correo: Correo
    comprobante: Literal["BOLETA", "FACTURA"]
    ruc: Annotated[str, StringConstraints(pattern=r"^(10|15|17|20)\d{9}$")] | None = None
    acepto: Literal[True]
    colegio: str | None = Field(None, description="Código del colegio si renueva o mejora; lo pone el servicio académico, nunca el navegador")

    @model_validator(mode="after")
    def con_ruc(self):
        if self.comprobante == "FACTURA" and not self.ruc:
            raise ValueError("La factura necesita RUC")
        if self.comprobante == "BOLETA":
            self.ruc = None
        return self


class Pago(BaseModel):
    resultado: Literal["aprobado", "pendiente", "rechazado"]


class Activacion(BaseModel):
    token: str = Field(min_length=20, max_length=100)
    contrasena: str = Field(min_length=12, max_length=64)


class Token(BaseModel):
    token: str = Field(min_length=20, max_length=100)


class Solicitud(BaseModel):
    tipo: Literal["PILOTO", "DEMO", "SOPORTE"]
    institucion: Institucion
    nombre: Texto
    correo: Correo
    mensaje: Annotated[str, StringConstraints(strip_whitespace=True, max_length=500)] | None = None


class Alta(BaseModel):
    codigo: str = Field(pattern=r"^[a-z0-9]+(-[a-z0-9]+)*$", max_length=40)
    nombre: Institucion
    correo: Correo
    plan: PlanPago


# --- Utilidades ---

def _ahora() -> datetime:
    return datetime.now(UTC)


def _fin_de_periodo(desde: datetime) -> datetime:
    """El plan dura hasta las 11:59 p. m. (hora de Lima) del día 30."""
    return (desde.astimezone(LIMA) + PERIODO).replace(hour=23, minute=59, second=59, microsecond=0)


def _enviar(para: str, asunto: str, texto: str) -> bool:
    """Si el correo falla, el pedido no se pierde: el enlace se puede reenviar."""
    m = EmailMessage()
    m["From"], m["To"], m["Subject"] = os.environ.get("MAIL_FROM", "AYNI <no-responder@ayni.local>"), para, asunto
    m.set_content(texto + "\n\nAYNI · Proyecto académico de la Universidad Nacional del Santa")
    try:
        if os.environ.get("AWS_ROL_GOOGLE"):
            sesion().client("ses").send_raw_email(RawMessage={"Data": m.as_bytes()})
            return True
        with smtplib.SMTP(os.environ.get("MAIL_HOST", "mailpit"), int(os.environ.get("MAIL_PORT", "1025")), timeout=8) as s:
            if os.environ.get("MAIL_USERNAME"):
                s.starttls()
                s.login(os.environ["MAIL_USERNAME"], os.environ["MAIL_PASSWORD"])
            s.send_message(m)
        return True
    except (OSError, smtplib.SMTPException, BotoCoreError, ClientError) as e:
        registro.error("No se pudo enviar un correo", extra={"datos": {"asunto": asunto, "error": type(e).__name__}})
        return False


def _academico(metodo: str, ruta: str, **kw) -> dict:
    try:
        r = httpx.request(metodo, f"{ACADEMICO}/api/v1/interno/{ruta}", headers={"X-Ayni-Clave": os.environ.get("AYNI_CLAVE_INTERNA", ""), "Accept": "application/json"}, timeout=120, **kw)
        r.raise_for_status()
        return r.json()
    except httpx.HTTPError as e:
        registro.error("El servicio académico no respondió", extra={"datos": {"ruta": ruta, "error": type(e).__name__}})
        raise HTTPException(502, "No pudimos preparar el espacio del colegio. Inténtalo de nuevo en unos minutos.") from e


def _evento(c, colegio_id: int | None, tipo: str, **detalle) -> None:
    c.execute("INSERT INTO evento (colegio_id, tipo, detalle) VALUES (%s, %s, %s)", (colegio_id, tipo, Jsonb(detalle, dumps=lambda d: json.dumps(d, default=str))))


def _hash(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def _invitar(c, institucion, administrador, correo, plan, compra_id=None, por_aprobar=False) -> str:
    # El enlace nuevo anula los anteriores de su tipo
    c.execute("UPDATE invitacion SET vence_en = now() WHERE correo = %s AND usada_en IS NULL AND compra_id IS NOT DISTINCT FROM %s AND por_aprobar = %s", (correo, compra_id, por_aprobar))
    token = secrets.token_urlsafe(32)
    c.execute("INSERT INTO invitacion (token_hash, institucion, administrador, correo, plan, compra_id, vence_en, por_aprobar) VALUES (%s, %s, %s, %s, %s, %s, %s, %s)",
              (_hash(token), institucion, administrador, correo, plan, compra_id, _ahora() + (APROBACION if por_aprobar else INVITACION), por_aprobar))
    return token


def _correo_aprobacion(correo: str, administrador: str, institucion: str, token: str) -> None:
    _enviar(APRUEBA, f"Colegio por aceptar: {' '.join(institucion.split())}", f"{institucion} pidió un espacio en AYNI.\n\nAdministrador: {administrador}\nCorreo: {correo}\n\n"
            f"Revisa los datos y acepta aquí:\n{PORTAL}/aprobar?token={token}\n\nSi no lo conoces, ignora este mensaje: sin tu aprobación no se crea nada.")


def _correo_nuevo(correo: str, administrador: str, institucion: str, token: str) -> None:
    (_correo_aprobacion if APRUEBA else _correo_invitacion)(correo, administrador, institucion, token)


def _correo_invitacion(correo: str, administrador: str, institucion: str, token: str) -> bool:
    return _enviar(correo, "Activa tu acceso a AYNI", f"Hola, {administrador}.\n\nCrea tu contraseña para administrar el espacio de {institucion}:\n{PORTAL}/activar?token={token}\n\n"
            "Tu usuario es este correo. El enlace es personal, sirve una sola vez y vence en 24 horas.")


def _codigo(c, nombre: str) -> str:
    limpio = unicodedata.normalize("NFKD", nombre).encode("ascii", "ignore").decode().lower()
    limpio = re.sub(r"^(i\W*e\W*p?\W+|institucion educativa (privada )?|colegio )", "", limpio)
    base = re.sub(r"[^a-z0-9]+", "-", limpio).strip("-")[:30].strip("-") or "colegio"
    codigo, n = base, 1
    while c.execute("SELECT 1 FROM colegio WHERE codigo = %s", (codigo,)).fetchone():
        n += 1
        codigo = f"{base}-{n}"
    return codigo


def _estado(col: dict, ahora: datetime | None = None) -> dict:
    ahora = ahora or _ahora()
    borrado = col["vence_en"] + GRACIA if col["vence_en"] else None
    estado = "ELIMINADO" if col["eliminado_en"] or (borrado and ahora > borrado) else "VENCIDO" if col["vence_en"] and ahora > col["vence_en"] else "ACTIVO"
    return {
        "codigo": col["codigo"], "nombre": col["nombre"], "correo": col["correo"], "estado": estado, "vence_en": col["vence_en"],
        "ultimo_dia_en": borrado, "eliminacion_en": borrado and borrado + timedelta(seconds=1), "eliminado_en": col["eliminado_en"],
        "plan": {k: col[k] for k in ("plan", "plan_nombre", "precio", "estudiantes", "aulas", "gb", "predicciones", "acompanamiento")},
    }


COLEGIO = "SELECT c.*, p.nombre AS plan_nombre, p.precio, p.estudiantes, p.aulas, p.gb, p.predicciones, p.acompanamiento FROM colegio c JOIN plan p ON p.codigo = c.plan"
COMPRA = "SELECT k.*, p.nombre AS plan_nombre FROM compra k JOIN plan p ON p.codigo = k.plan"


def _ver_compra(k: dict) -> dict:
    return {c: k[c] for c in ("clave", "pedido", "plan", "plan_nombre", "institucion", "administrador", "correo", "comprobante", "importe", "estado", "vigencia_desde", "vigencia_hasta")} | {"renovacion": k["colegio_id"] is not None, "por_aprobar": bool(APRUEBA)}


def _buscar_compra(c, clave: UUID, bloquear=False) -> dict:
    k = c.execute(COMPRA + " WHERE k.clave = %s" + (" FOR UPDATE OF k" if bloquear else ""), (clave,)).fetchone()
    if not k:
        raise HTTPException(404, "No encontramos ese pedido.")
    return k


# --- Planes y contacto ---

@app.get("/v1/planes", tags=["planes"], summary="Planes Cloud", dependencies=privado)
def planes():
    with _conexion() as c:
        return {"planes": c.execute("SELECT * FROM plan ORDER BY orden").fetchall()}


@app.post("/v1/solicitudes", tags=["contacto"], summary="Pedir un piloto, una demo o soporte", status_code=201, dependencies=privado)
def solicitar(d: Solicitud):
    with _conexion() as c:
        c.execute("INSERT INTO solicitud (tipo, institucion, nombre, correo, mensaje) VALUES (%s, %s, %s, %s, %s)", (d.tipo, d.institucion, d.nombre, d.correo, d.mensaje))
    return {"mensaje": "Recibimos tu solicitud. Te escribiremos al correo que indicaste."}


# --- Exploración gratis y activación ---

@app.post("/v1/registros", tags=["registro"], summary="Pedir una cuenta de exploración", status_code=202, dependencies=privado)
def registrar(d: Registro):
    with _conexion() as c:
        existe = c.execute("SELECT codigo FROM colegio WHERE correo = %s AND eliminado_en IS NULL", (d.correo,)).fetchone()
        token = None if existe else _invitar(c, d.institucion, d.administrador, d.correo, "gratis", por_aprobar=bool(APRUEBA))
    if existe:
        _enviar(d.correo, "Ya tienes un espacio en AYNI", f"Tu colegio ya está registrado. Ingresa en {PORTAL}/ingresar/administracion con el código {existe['codigo']}.")
    else:
        _correo_nuevo(d.correo, d.administrador, d.institucion, token)
    # La misma respuesta en ambos casos: no revela qué correos tienen cuenta
    return {"mensaje": "Recibimos tu solicitud. Cuando la aceptemos, tendrás tu enlace de acceso." if APRUEBA else "Te enviamos un enlace para verificar tu correo y crear tu contraseña.", "por_aprobar": bool(APRUEBA)}


@app.post("/v1/invitaciones/ver", tags=["registro"], summary="Datos de una invitación vigente", dependencies=privado)
def ver_invitacion(d: Token, aprobar: bool = False):
    with _conexion() as c:
        i = c.execute("SELECT i.institucion, i.administrador, i.correo, p.nombre AS plan FROM invitacion i JOIN plan p ON p.codigo = i.plan WHERE token_hash = %s AND usada_en IS NULL AND vence_en > now() AND por_aprobar = %s", (_hash(d.token), aprobar)).fetchone()
    if not i:
        raise HTTPException(410, "El enlace ya se usó o venció. Pide uno nuevo.")
    return i


@app.post("/v1/invitaciones/reenviar", tags=["registro"], summary="Cambiar un enlace vencido por uno nuevo", status_code=202, dependencies=privado)
def reenviar_invitacion(d: Token):
    with _conexion() as c:
        i = c.execute("SELECT * FROM invitacion WHERE token_hash = %s AND usada_en IS NULL AND NOT por_aprobar", (_hash(d.token),)).fetchone()
        token = i and _invitar(c, i["institucion"], i["administrador"], i["correo"], i["plan"], i["compra_id"])
    if token:
        _correo_invitacion(i["correo"], i["administrador"], i["institucion"], token)
    return {"mensaje": "Si el enlace era válido, enviamos uno nuevo al correo institucional."}


@app.post("/v1/invitaciones/aprobar", tags=["registro"], summary="Aceptar un colegio y crear su enlace de acceso", dependencies=privado)
def aprobar(d: Token):
    """Se puede repetir: mientras el colegio no active su espacio, entrega un enlace nuevo."""
    with _conexion() as c:
        i = c.execute("SELECT * FROM invitacion WHERE token_hash = %s AND por_aprobar AND vence_en > now() FOR UPDATE", (_hash(d.token),)).fetchone()
        if not i:
            raise HTTPException(410, "El enlace venció o hay una solicitud más nueva de este colegio.")
        if c.execute("SELECT 1 FROM colegio WHERE correo = %s AND eliminado_en IS NULL", (i["correo"],)).fetchone():
            raise HTTPException(409, "Este colegio ya activó su espacio.")
        token = _invitar(c, i["institucion"], i["administrador"], i["correo"], i["plan"], i["compra_id"])
        _evento(c, None, "COLEGIO_ACEPTADO", invitacion=i["id"])
    enviado = _correo_invitacion(i["correo"], i["administrador"], i["institucion"], token)
    # Quien aprueba recibe el enlace por si el correo no llega al colegio
    return {"institucion": i["institucion"], "correo": i["correo"], "enviado": bool(enviado), "enlace": f"{PORTAL}/activar?token={token}"}


@app.post("/v1/invitaciones/activar", tags=["registro"], summary="Crear el espacio del colegio y su administrador", status_code=201, dependencies=privado)
def activar(d: Activacion):
    with _conexion() as c:
        # La fila queda bloqueada hasta terminar: dos clics no crean dos colegios
        i = c.execute("SELECT * FROM invitacion WHERE token_hash = %s AND usada_en IS NULL AND vence_en > now() AND NOT por_aprobar FOR UPDATE", (_hash(d.token),)).fetchone()
        if not i:
            raise HTTPException(410, "El enlace ya se usó o venció. Pide uno nuevo.")
        c.execute("SELECT pg_advisory_xact_lock(712027)")
        compra = c.execute("SELECT * FROM compra WHERE id = %s", (i["compra_id"],)).fetchone() if i["compra_id"] else None
        codigo = _codigo(c, i["institucion"])
        col = c.execute("INSERT INTO colegio (codigo, nombre, correo, plan, vence_en) VALUES (%s, %s, %s, %s, %s) RETURNING id",
                        (codigo, i["institucion"], i["correo"], i["plan"], compra and compra["vigencia_hasta"])).fetchone()
        c.execute("UPDATE invitacion SET usada_en = now(), colegio_id = %s WHERE id = %s", (col["id"], i["id"]))
        if compra:
            c.execute("UPDATE compra SET colegio_id = %s WHERE id = %s", (col["id"], compra["id"]))
        _evento(c, col["id"], "ESPACIO_CREADO", plan=i["plan"])
        # Si falla, se deshace todo y el enlace sigue sirviendo
        _academico("POST", "colegios", json={"codigo": codigo, "nombre": i["institucion"], "administrador": i["administrador"], "correo": i["correo"], "contrasena": d.contrasena})
    return {"mensaje": "Tu espacio está listo.", "codigo": codigo, "usuario": i["correo"]}


# --- Compras (pago simulado) ---

@app.post("/v1/compras", tags=["compras"], summary="Crear un pedido", status_code=201, dependencies=privado)
def comprar(d: Compra):
    with _conexion() as c:
        colegio_id = None
        if d.colegio:
            col = c.execute(COLEGIO + " WHERE c.codigo = %s", (d.colegio,)).fetchone()
            if not col or _estado(col)["estado"] == "ELIMINADO":
                raise HTTPException(404, "No encontramos ese colegio.")
            colegio_id = col["id"]
        elif c.execute("SELECT 1 FROM colegio WHERE correo = %s AND eliminado_en IS NULL", (d.correo,)).fetchone():
            raise HTTPException(409, "Ese correo ya administra un colegio. Ingresa y cambia tu plan desde Planes y suscripción.")
        precio = c.execute("SELECT precio FROM plan WHERE codigo = %s", (d.plan,)).fetchone()["precio"]
        k = c.execute("INSERT INTO compra (pedido, plan, colegio_id, institucion, administrador, correo, comprobante, ruc, importe) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s) RETURNING clave",
                      (f"AYNI-{_ahora().astimezone(LIMA):%y%m%d}-{secrets.token_hex(3).upper()}", d.plan, colegio_id, d.institucion, d.administrador, d.correo, d.comprobante, d.ruc, precio)).fetchone()
        return _ver_compra(_buscar_compra(c, k["clave"]))


@app.get("/v1/compras/{clave}", tags=["compras"], summary="Estado de un pedido", dependencies=privado)
def ver_compra(clave: UUID):
    with _conexion() as c:
        return _ver_compra(_buscar_compra(c, clave))


@app.post("/v1/compras/{clave}/pago-simulado", tags=["compras"], summary="Respuesta de la pasarela de prueba", dependencies=privado)
def pagar(clave: UUID, d: Pago):
    if os.environ.get("AYNI_PAGO_SIMULADO", "1") != "1":
        raise HTTPException(404, "La pasarela de prueba está desactivada.")
    token = None
    with _conexion() as c:
        k = _buscar_compra(c, clave, bloquear=True)
        if k["estado"] == "PAGADA":
            return _ver_compra(k)
        if d.resultado != "aprobado":
            c.execute("UPDATE compra SET estado = %s WHERE id = %s", ("PENDIENTE" if d.resultado == "pendiente" else "RECHAZADA", k["id"]))
        else:
            desde = _ahora()
            if k["colegio_id"]:
                col = c.execute("SELECT * FROM colegio WHERE id = %s FOR UPDATE", (k["colegio_id"],)).fetchone()
                if _estado(c.execute(COLEGIO + " WHERE c.id = %s", (col["id"],)).fetchone())["estado"] == "ELIMINADO":
                    raise HTTPException(410, "El espacio ya fue eliminado.")
                # Renovar el mismo plan antes de que venza suma días; cambiar de plan empieza hoy
                if col["plan"] == k["plan"] and col["vence_en"] and col["vence_en"] > desde:
                    desde = col["vence_en"]
            hasta = _fin_de_periodo(desde)
            c.execute("UPDATE compra SET estado = 'PAGADA', pagada_en = now(), vigencia_desde = %s, vigencia_hasta = %s WHERE id = %s", (desde, hasta, k["id"]))
            if k["colegio_id"]:
                c.execute("UPDATE colegio SET plan = %s, vence_en = %s, aviso_7 = false, aviso_1 = false WHERE id = %s", (k["plan"], hasta, k["colegio_id"]))
                _evento(c, k["colegio_id"], "PLAN_PAGADO", plan=k["plan"], pedido=k["pedido"], hasta=hasta)
            else:
                token = _invitar(c, k["institucion"], k["administrador"], k["correo"], k["plan"], k["id"], por_aprobar=bool(APRUEBA))
        k = _buscar_compra(c, clave)
    if token:
        _correo_nuevo(k["correo"], k["administrador"], k["institucion"], token)
    return _ver_compra(k)


@app.post("/v1/compras/{clave}/invitacion", tags=["compras"], summary="Reenviar la invitación de un pedido pagado", status_code=202, dependencies=privado)
def reenviar(clave: UUID):
    with _conexion() as c:
        k = _buscar_compra(c, clave, bloquear=True)
        if k["estado"] != "PAGADA" or k["colegio_id"]:
            raise HTTPException(409, "Este pedido no tiene una invitación pendiente.")
        token = _invitar(c, k["institucion"], k["administrador"], k["correo"], k["plan"], k["id"], por_aprobar=bool(APRUEBA))
    _correo_nuevo(k["correo"], k["administrador"], k["institucion"], token)
    return {"mensaje": "Volvimos a enviar tu solicitud." if APRUEBA else "Enviamos un enlace nuevo. El anterior ya no sirve."}


# --- Ciclo de vida del colegio ---

@app.get("/v1/colegios/{codigo}", tags=["colegios"], summary="Plan, estado y fechas de un colegio", dependencies=privado)
def ver_colegio(codigo: str):
    with _conexion() as c:
        col = c.execute(COLEGIO + " WHERE c.codigo = %s", (codigo,)).fetchone()
    if not col:
        raise HTTPException(404, "No encontramos ese colegio.")
    return _estado(col)


@app.post("/v1/tareas/diarias", tags=["operación"], summary="Avisos de vencimiento y borrado definitivo", dependencies=privado)
def tareas_diarias():
    """La llama Cloud Scheduler una vez al día. Se puede repetir sin efectos dobles."""
    avisos = eliminados = 0
    with _conexion() as c:
        lista = c.execute(COLEGIO + " WHERE c.vence_en < now() AND c.eliminado_en IS NULL").fetchall()
    for col in lista:
        limite = col["vence_en"] + GRACIA
        falta = limite - _ahora()
        if falta <= timedelta(0):
            _academico("DELETE", f"colegios/{col['codigo']}")
            with _conexion() as c:
                c.execute("UPDATE colegio SET eliminado_en = now() WHERE id = %s", (col["id"],))
                _evento(c, col["id"], "ESPACIO_ELIMINADO")
            _enviar(col["correo"], "Eliminamos tu espacio de AYNI", f"Terminó el periodo de conservación de {col['nombre']} y sus datos académicos se eliminaron.")
            eliminados += 1
            continue
        for dias, columna in ((1, "aviso_1"), (7, "aviso_7")):
            if falta <= timedelta(days=dias) and not col[columna]:
                with _conexion() as c:
                    c.execute("UPDATE colegio SET aviso_7 = true, aviso_1 = aviso_1 OR %s WHERE id = %s", (dias == 1, col["id"]))
                _enviar(col["correo"], f"Tu espacio de AYNI se eliminará en {dias} {'día' if dias == 1 else 'días'}",
                        f"Renueva tu plan o exporta tus datos hasta el {limite.astimezone(LIMA):%d/%m/%Y} a las 11:59 p. m.: {PORTAL}/admin/plan")
                avisos += 1
                break
    return {"avisos": avisos, "eliminados": eliminados}


@app.post("/v1/colegios", tags=["colegios"], summary="Dar de alta un colegio ya cargado (piloto)", status_code=201, dependencies=privado)
def alta(d: Alta):
    """Lo usa la instalación para el colegio piloto, cuyo esquema se carga aparte."""
    with _conexion() as c:
        c.execute("INSERT INTO colegio (codigo, nombre, correo, plan, vence_en) VALUES (%s, %s, %s, %s, %s) ON CONFLICT (codigo) DO NOTHING",
                  (d.codigo, d.nombre, d.correo, d.plan, _fin_de_periodo(_ahora())))
    return {"codigo": d.codigo}
