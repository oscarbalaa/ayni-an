"""Modelo de riesgo: árboles de decisión guardados en JSON. No necesita scikit-learn para predecir ni para explicar."""

import json
import math
from pathlib import Path

VARIABLES = [
    "semana", "asistencia", "asistencia_reciente", "tardanzas", "promedio", "promedio_minimo", "tendencia",
    "no_entregadas", "incidencias", "gravedad_conducta", "llamadas_direccion", "citas_apoderado",
    "promedio_previo", "asistencia_previa",
]

# Señales que miden lo mismo se explican juntas
GRUPOS = {
    "asistencia": ["asistencia", "asistencia_reciente", "asistencia_previa"],
    "tardanzas": ["tardanzas"],
    "promedio": ["promedio", "promedio_minimo", "promedio_previo"],
    "tendencia": ["tendencia"],
    "no_entregadas": ["no_entregadas"],
    "conducta": ["incidencias", "gravedad_conducta"],
    "direccion": ["llamadas_direccion", "citas_apoderado"],
}


def completar(fila: dict, medianas: dict) -> list[float]:
    """Lo que falta se completa con la mediana de los datos de entrenamiento."""
    return [float(fila[v]) if fila.get(v) is not None else medianas[v] for v in VARIABLES]


class Modelo:
    def __init__(self, ruta: Path):
        self.d = json.loads(ruta.read_text(encoding="utf-8"))

    @property
    def version(self) -> str:
        return self.d["version"]

    def predecir(self, fila: dict) -> dict:
        """
        Cada árbol parte del caso promedio y sube o baja el riesgo en cada pregunta. Sumar esos cambios por señal
        explica el resultado de forma exacta, en escala logit: logit(probabilidad) = base + contribuciones.
        """
        x, arboles = completar(fila, self.d["medianas"]), self.d["arboles"]
        aporte, base = [0.0] * len(VARIABLES), self.d["inicio"]
        for t in arboles:
            var, corte, izq, der, valor = t["var"], t["corte"], t["izq"], t["der"], t["valor"]
            n = 0
            base += valor[0]
            while var[n] >= 0:
                hijo = izq[n] if x[var[n]] <= corte[n] else der[n]
                aporte[var[n]] += valor[hijo] - valor[n]
                n = hijo
        aporte = dict(zip(VARIABLES, aporte))
        p = 1 / (1 + math.exp(-base - sum(aporte.values())))
        factores = [{"variable": g, "contribucion": round(sum(aporte[v] for v in vs), 4)} for g, vs in GRUPOS.items()]
        factores.sort(key=lambda f: -abs(f["contribucion"]))
        u = self.d["umbrales"]
        nivel = "ALTO" if p >= u["alto"] else "MEDIO" if p >= u["medio"] else "BAJO"
        return {"probabilidad": round(p, 4), "nivel": nivel, "base": round(base, 4), "factores": factores}
