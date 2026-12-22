"""RF-70 a RF-73, RF-82: predicción, explicación y datos personales."""

import math

from app.main import app, modelo
from app.modelo import VARIABLES
from fastapi.testclient import TestClient

api = TestClient(app, headers={"X-Ayni-Clave": "clave-de-prueba"})
BIEN = {"ref": "a", "semana": 7, "asistencia": 98, "asistencia_reciente": 100, "promedio": 16, "promedio_minimo": 14, "tendencia": 0.5, "no_entregadas": 0}
MAL = {"ref": "b", "semana": 7, "asistencia": 78, "asistencia_reciente": 60, "promedio": 10, "promedio_minimo": 7, "tendencia": -3, "no_entregadas": 40, "incidencias": 4, "gravedad_conducta": 8, "llamadas_direccion": 3}


def predecir(*e):
    return api.post("/v1/predicciones", json={"estudiantes": list(e)})


def test_distingue_y_ordena_los_factores():
    bien, mal = predecir(BIEN, MAL).json()["predicciones"]
    assert (bien["ref"], bien["nivel"], mal["nivel"]) == ("a", "BAJO", "ALTO")
    pesos = [abs(f["contribucion"]) for f in mal["factores"]]
    assert pesos == sorted(pesos, reverse=True)


def test_la_explicacion_suma_la_probabilidad():
    for p in predecir(BIEN, MAL).json()["predicciones"]:
        # "semana" no se muestra como señal: su aporte es lo que falta
        z = math.log(p["probabilidad"] / (1 - p["probabilidad"]))
        assert abs(z - p["base"] - sum(f["contribucion"] for f in p["factores"])) < 0.6


def test_empeorar_una_senal_nunca_baja_el_riesgo():
    base = {k: v for k, v in MAL.items() if k != "ref"} | {"asistencia": 92, "promedio": 13}
    p = lambda **c: modelo.predecir(base | c)["probabilidad"]
    for variable, valores in {"asistencia": (100, 95, 88, 80, 60), "promedio": (18, 14, 12, 10, 6), "llamadas_direccion": (0, 1, 2, 4), "gravedad_conducta": (0, 2, 5, 9)}.items():
        serie = [p(**{variable: v}) for v in valores]
        assert serie == sorted(serie), variable


def test_acepta_senales_faltantes_y_rechaza_datos_personales():
    assert predecir({"ref": "x", "semana": 2}).status_code == 200
    assert predecir(BIEN | {"nombre": "Ana"}).status_code == 422
    assert predecir(BIEN | {"asistencia": 140}).status_code == 422


def test_pide_clave_y_publica_estado_y_metricas():
    assert TestClient(app).post("/v1/predicciones", json={"estudiantes": [BIEN]}).status_code == 401
    assert api.get("/salud").json()["modelo"] == modelo.version
    assert "ayni_predicciones_total" in api.get("/metricas").text
    assert api.get("/v1/modelo").json()["datos"]["tipo"] == "SINTÉTICOS"
    assert set(modelo.d["medianas"]) == set(VARIABLES)
