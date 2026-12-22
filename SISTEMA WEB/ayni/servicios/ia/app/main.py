"""Servicio de IA: estima el riesgo académico y explica por qué. No recibe nombres ni documentos."""

from collections import Counter as Conteo
from pathlib import Path

from fastapi import Depends
from prometheus_client import Counter
from pydantic import BaseModel, ConfigDict, Field

from app.modelo import Modelo
from comun.base import clave_interna, crear_app, registro

modelo = Modelo(Path(__file__).parent / "modelo.json")
NIVELES = Counter("ayni_predicciones_total", "Predicciones por nivel de riesgo", ["nivel", "version"])

app = crear_app(
    "ia", "AYNI · Servicio de IA",
    "Probabilidad de que un estudiante termine el bimestre con asistencia menor de 85 % o promedio menor de 11. "
    "Entrenado con datos sintéticos: orienta la revisión del tutor, no decide.",
    lambda: {"modelo": modelo.version},
)


class Senales(BaseModel):
    """Señales de un estudiante hasta la fecha de corte. Lo que falte se completa con la mediana."""

    model_config = ConfigDict(extra="forbid")  # así nunca entra un nombre o un DNI por error

    ref: str = Field(max_length=64, description="Referencia sin datos personales; vuelve igual en la respuesta")
    semana: float = Field(ge=1, le=20)
    asistencia: float | None = Field(None, ge=0, le=100)
    asistencia_reciente: float | None = Field(None, ge=0, le=100)
    tardanzas: float | None = Field(None, ge=0, le=100)
    promedio: float | None = Field(None, ge=0, le=20)
    promedio_minimo: float | None = Field(None, ge=0, le=20)
    tendencia: float | None = Field(None, ge=-20, le=20)
    no_entregadas: float | None = Field(None, ge=0, le=100)
    incidencias: float = Field(0, ge=0)
    gravedad_conducta: float = Field(0, ge=0)
    llamadas_direccion: float = Field(0, ge=0)
    citas_apoderado: float = Field(0, ge=0)
    promedio_previo: float | None = Field(None, ge=0, le=20)
    asistencia_previa: float | None = Field(None, ge=0, le=100)


class Pedido(BaseModel):
    estudiantes: list[Senales] = Field(min_length=1, max_length=2000)


class Factor(BaseModel):
    variable: str
    contribucion: float = Field(description="Positivo sube el riesgo; negativo lo baja (escala logit)")


class Prediccion(BaseModel):
    ref: str
    probabilidad: float
    nivel: str
    base: float
    factores: list[Factor]


class Respuesta(BaseModel):
    modelo: str
    version: str
    predicciones: list[Prediccion]


@app.post("/v1/predicciones", tags=["predicción"], summary="Evaluar estudiantes", response_model=Respuesta, dependencies=[Depends(clave_interna)])
def predecir(pedido: Pedido):
    salida = []
    for e in pedido.estudiantes:
        r = modelo.predecir(e.model_dump(exclude={"ref"}))
        NIVELES.labels(r["nivel"], modelo.version).inc()
        salida.append({"ref": e.ref, **r})
    # Solo totales: con esto Cloud Logging separa las métricas de la IA de las de la nube
    niveles = Conteo(x["nivel"] for x in salida)
    registro.info("predicciones", extra={"datos": {"servicio": "ia", "version": modelo.version, "total": len(salida), "alto": niveles["ALTO"], "medio": niveles["MEDIO"], "bajo": niveles["BAJO"]}})
    return {"modelo": modelo.d["nombre"], "version": modelo.version, "predicciones": salida}


@app.get("/v1/modelo", tags=["predicción"], summary="Ficha del modelo activo", dependencies=[Depends(clave_interna)])
def ficha():
    return {k: modelo.d[k] for k in ("nombre", "version", "algoritmo", "datos", "entrenado_con", "umbrales", "metricas_prueba")}
