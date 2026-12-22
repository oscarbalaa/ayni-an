"""
Análisis complementario con las predicciones guardadas de 2026 (no entrena ni cambia el modelo).

Responde a las hipótesis de la Unidad I: diferencia de aciertos (McNemar), sensibilidad, anticipación, calibración
y peso de cada señal en las explicaciones. Uso: python analisis.py
"""

import csv
import json
import math
import sys
from pathlib import Path

import numpy as np

AQUI = Path(__file__).parent
sys.path.insert(0, str(AQUI.parent))
from app.modelo import Modelo

R = AQUI / "resultados"
metricas = json.loads((R / "metricas.json").read_text(encoding="utf-8"))["prueba_2026"]
U_REGLAS, U_MODELO = metricas["reglas v0"]["umbral"], metricas["boosting"]["umbral"]
pred = list(csv.DictReader((R / "prueba_2026.csv").open()))
filas = [f for f in csv.DictReader((AQUI / "datos/senales.csv").open()) if f["anio"] == "2026"]
y = np.array([float(p["riesgo"]) for p in pred]) == 1
reglas, modelo = (np.array([float(p[c]) for p in pred]) for c in ("reglas", "boosting"))
assert [float(f["riesgo"]) == 1 for f in filas] == y.tolist(), "Las predicciones no corresponden a las filas de 2026"
a, b = reglas >= U_REGLAS, modelo >= U_MODELO


def mcnemar(x, z):
    """Prueba exacta de dos colas sobre los pares en que solo uno acierta"""
    solo_x, solo_z = int((x & ~z).sum()), int((~x & z).sum())
    n, k = solo_x + solo_z, min(solo_x, solo_z)
    return {"solo_reglas": solo_x, "solo_modelo": solo_z, "p": min(1.0, 2 * sum(math.comb(n, i) for i in range(k + 1)) / 2**n)}


grupos = {}
for i, f in enumerate(filas):
    grupos.setdefault(f["estudiante"], []).append(i)
claves, rng = list(grupos), np.random.default_rng(2026)
ds, dp = [], []
for _ in range(1000):
    i = np.concatenate([grupos[claves[j]] for j in rng.integers(0, len(claves), len(claves))])
    ds.append((b[i] & y[i]).sum() / y[i].sum() - (a[i] & y[i]).sum() / y[i].sum())
    dp.append((b[i] & y[i]).sum() / b[i].sum() - (a[i] & y[i]).sum() / a[i].sum())
ic = lambda v: [float(x) for x in np.percentile(v, [2.5, 97.5])]

cortes = [0, 0.05, 0.1, 0.2, 0.4, 0.6, 0.8, 1.01]
calibracion = [{"desde": d, "hasta": min(h, 1), "n": int(m.sum()), "estimada": float(modelo[m].mean()), "observada": float(y[m].mean())} for d, h in zip(cortes, cortes[1:]) for m in [(modelo >= d) & (modelo < h)]]

servido, aporte = Modelo(AQUI.parent / "app/modelo.json"), {}
for f in filas:
    for x in servido.predecir({k: float(v) if v else None for k, v in f.items() if k != "estudiante"})["factores"]:
        aporte.setdefault(x["variable"], []).append(abs(x["contribucion"]))
aporte = {k: float(np.mean(v)) for k, v in aporte.items()}
total = sum(aporte.values())

cortes_por = {}
for i, f in enumerate(filas):
    cortes_por.setdefault((f["estudiante"], f["bimestre"]), {})[int(float(f["semana"]))] = i
casos = [s for s in cortes_por.values() if 7 in s and y[s[7]]]
primera = {n: {str(w): sum(next((k for k in (3, 5, 7) if k in s and h[s[k]]), None) == w for s in casos) for w in (3, 5, 7, None)} for n, h in (("reglas", a), ("modelo", b))}

salida = {
    "mcnemar_aciertos": mcnemar(a == y, b == y), "mcnemar_casos_detectados": mcnemar(a[y], b[y]),
    "ic95_diferencia_sensibilidad": ic(ds), "ic95_diferencia_precision": ic(dp), "calibracion": calibracion,
    "peso_medio_por_senal": {k: {"logit": round(v, 3), "parte": round(v / total, 3)} for k, v in sorted(aporte.items(), key=lambda x: -x[1])},
    "primera_semana_con_aviso_alto": {"casos_en_semana_7": len(casos), **primera},
}
(R / "analisis.json").write_text(json.dumps(salida, ensure_ascii=False, indent=1), encoding="utf-8")
print(json.dumps(salida, ensure_ascii=False, indent=1))
