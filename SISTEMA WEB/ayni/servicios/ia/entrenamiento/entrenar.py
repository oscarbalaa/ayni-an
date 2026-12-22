"""
Entrena y evalúa la IA de AYNI con datos SINTÉTICOS de la IEP piloto.

Pregunta: con lo que se sabe hasta la semana 3, 5 o 7, ¿el estudiante terminará el resto del bimestre con
asistencia menor de 85 % o promedio menor de 11?

Protocolo:
  2024 = entrenamiento · 2025 = elección de modelo y umbrales · 2026 = prueba.
  Regla fijada de antemano: se usa la regresión logística, más simple, salvo que un modelo de árboles la supere
  por más de 0,02 de PR-AUC en 2025.

Historia de las corridas (2026 se miró dos veces, ver docs/ia.md):
  1. La logística quedó a 0,043 del bosque en 2025, así que la regla obligó a usar el bosque.
     Además, el umbral MEDIO buscaba avisar al 90 % de los casos y marcaba a casi la mitad del colegio.
  2. Con 2025 se compararon variantes de árboles que nunca bajan el riesgo cuando empeora una señal (monótonas).
     El gradient boosting monótono empató al bosque libre (0,707 y 0,708) y es el que se usa: es coherente al
     explicarse y ocupa poco. MEDIO + ALTO se limita al 20 % de 2025, lo que un tutor puede revisar.

Uso: python entrenar.py     (requiere requirements.txt de esta carpeta)
"""

import csv
import hashlib
import json
import sys
from pathlib import Path

import numpy as np
from sklearn.ensemble import HistGradientBoostingClassifier, RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import average_precision_score, brier_score_loss, confusion_matrix, precision_recall_curve, roc_auc_score
from sklearn.preprocessing import StandardScaler

AQUI = Path(__file__).parent
sys.path.insert(0, str(AQUI.parent))
from app.modelo import VARIABLES, Modelo, completar

DATOS = AQUI / "datos" / "senales.csv"
SALIDA = AQUI / "resultados"
TRAMOS = {"asistencia": 90.0, "asistencia_reciente": 90.0, "promedio": 13.0, "promedio_minimo": 11.0}
# Más asistencia o mejores notas nunca suben el riesgo; más faltas de conducta nunca lo bajan
SENTIDO = {v: -1 for v in ("asistencia", "asistencia_reciente", "asistencia_previa", "promedio", "promedio_minimo", "promedio_previo", "tendencia")}
SENTIDO |= {v: 1 for v in ("tardanzas", "no_entregadas", "incidencias", "gravedad_conducta", "llamadas_direccion", "citas_apoderado")}
CONDUCTA = {"incidencias", "gravedad_conducta", "llamadas_direccion", "citas_apoderado"}
SEMILLA = 2026

filas = [{k: (v if k == "estudiante" else (float(v) if v != "" else None)) for k, v in f.items()} for f in csv.DictReader(DATOS.open())]
anio = np.array([int(f["anio"]) for f in filas])
y = np.array([int(f["riesgo"]) for f in filas])
quien = np.array([f["estudiante"] for f in filas])


def matriz(medianas):
    return np.array([completar(f, medianas) for f in filas])


def con_tramos(X):
    """La logística necesita una pendiente distinta por debajo de cada corte; los árboles la encuentran solos."""
    return np.column_stack([X] + [np.maximum(0, corte - X[:, VARIABLES.index(v)]) for v, corte in TRAMOS.items()])


def medianas_de(mascara):
    return {v: float(np.median([f[v] for f, m in zip(filas, mascara) if m and f[v] is not None])) for v in VARIABLES}


def reglas():
    """Línea base: las reglas de la Unidad I aplicadas al mismo corte."""
    p = []
    for f in filas:
        s = 0.1
        s += 0.5 if f["asistencia"] < 85 else 0.15 if f["asistencia"] < 90 else 0
        s += 0.5 if f["promedio"] < 11 else 0.15 if f["promedio"] < 12 else 0
        s += 0.15 if f["no_entregadas"] >= 30 else 0
        s += 0.15 if (f["tendencia"] or 0) <= -2 else 0
        p.append(min(0.99, s))
    return np.array(p)


def medir(yy, p, umbral):
    vn, fp, fn, vp = confusion_matrix(yy, p >= umbral, labels=[0, 1]).ravel()
    prec, rec = vp / max(1, vp + fp), vp / max(1, vp + fn)
    return {
        "n": len(yy), "casos": int(yy.sum()), "roc_auc": roc_auc_score(yy, p), "pr_auc": average_precision_score(yy, p),
        "brier": brier_score_loss(yy, p), "precision": prec, "sensibilidad": rec, "f1": 2 * prec * rec / max(1e-9, prec + rec),
        "especificidad": vn / (vn + fp), "vp": int(vp), "fp": int(fp), "fn": int(fn), "vn": int(vn), "umbral": float(umbral),
    }


def mejor_f1(yy, p):
    pr, re, u = precision_recall_curve(yy, p)
    return float(u[np.argmax(2 * pr[:-1] * re[:-1] / np.maximum(1e-9, pr[:-1] + re[:-1]))])


def intervalo(yy, ids, a, b=None, veces=300):
    """IC 95 % remuestreando estudiantes completos; con b, el de la diferencia a - b."""
    rng, grupos = np.random.default_rng(SEMILLA), {}
    for i, q in enumerate(ids):
        grupos.setdefault(q, []).append(i)
    claves, v = list(grupos), []
    for _ in range(veces):
        idx = np.concatenate([grupos[claves[j]] for j in rng.integers(0, len(claves), len(claves))])
        d = average_precision_score(yy[idx], a[idx])
        v.append(d - average_precision_score(yy[idx], b[idx]) if b is not None else d)
    return [float(np.percentile(v, 2.5)), float(np.percentile(v, 97.5))]


def logistica(c):
    return LogisticRegression(C=c, max_iter=3000)


def boosting(sin=frozenset()):
    sentido = [SENTIDO.get(v, 0) for v in VARIABLES if v not in sin]
    return HistGradientBoostingClassifier(max_iter=200, learning_rate=0.05, max_leaf_nodes=15, monotonic_cst=sentido, random_state=SEMILLA)


ent, val, pru = anio == 2024, anio == 2025, anio == 2026

# --- 1. Elección con 2025 ---
X = matriz(medianas_de(ent))
esc = StandardScaler().fit(con_tramos(X)[ent])
Z = esc.transform(con_tramos(X))
candidatos = {f"logistica C={c}": (logistica(c), Z) for c in (0.01, 0.1, 1.0)}
candidatos["bosque aleatorio"] = (RandomForestClassifier(150, max_depth=8, min_samples_leaf=10, random_state=SEMILLA, n_jobs=2), X)
candidatos["boosting monotono"] = (boosting(), X)
p25 = {k: m.fit(D[ent], y[ent]).predict_proba(D[val])[:, 1] for k, (m, D) in candidatos.items()}
base = reglas()
p25["reglas v0"] = base[val]
eleccion = {k: {"pr_auc": average_precision_score(y[val], v), "roc_auc": roc_auc_score(y[val], v)} for k, v in p25.items()}
mejor_log = max((k for k in eleccion if k.startswith("log")), key=lambda k: eleccion[k]["pr_auc"])
ganancia = eleccion["boosting monotono"]["pr_auc"] - eleccion[mejor_log]["pr_auc"]
assert ganancia > 0.02, "La regla ya no elige los árboles: revisar"
C = float(mejor_log.split("=")[1])
alto = mejor_f1(y[val], p25["boosting monotono"])
medio = float(min(alto, np.quantile(p25["boosting monotono"], 0.80)))
alto_log, umbral_reglas = mejor_f1(y[val], p25[mejor_log]), mejor_f1(y[val], base[val])

# --- 2. Modelo final con 2024 y 2025; prueba con 2026 ---
hist = ent | val
med = medianas_de(hist)
X = matriz(med)
m = boosting().fit(X[hist], y[hist])
p = m.predict_proba(X)[:, 1]
quedan = [i for i, v in enumerate(VARIABLES) if v not in CONDUCTA]
sin_conducta = boosting(CONDUCTA).fit(X[hist][:, quedan], y[hist]).predict_proba(X[:, quedan])[:, 1]
esc = StandardScaler().fit(con_tramos(X)[hist])
Z = esc.transform(con_tramos(X))
p_log = logistica(C).fit(Z[hist], y[hist]).predict_proba(Z)[:, 1]
nuevos = pru & ~np.isin(quien, quien[hist])

resumen = {
    "datos": {"tipo": "SINTÉTICOS", "filas": len(filas), "estudiantes": len(set(quien)), "sha256": hashlib.sha256(DATOS.read_bytes()).hexdigest()},
    "eleccion_2025": eleccion, "ganancia_pr_auc": ganancia, "elegido": "boosting monotono",
    "prueba_2026": {
        "reglas v0": medir(y[pru], base[pru], umbral_reglas),
        "boosting": medir(y[pru], p[pru], alto),
        "boosting, aviso MEDIO o ALTO": medir(y[pru], p[pru], medio),
        "boosting sin conducta ni direccion": medir(y[pru], sin_conducta[pru], alto),
        "logistica": medir(y[pru], p_log[pru], alto_log),
        "boosting, solo estudiantes nuevos": medir(y[nuevos], p[nuevos], alto),
    },
    "por_semana": {str(s): medir(y[k], p[k], alto) for s in (3, 5, 7) for k in [pru & (np.array([f["semana"] for f in filas]) == s)]},
    "ic95_pr_auc": {
        "boosting": intervalo(y[pru], quien[pru], p[pru]),
        "boosting - reglas": intervalo(y[pru], quien[pru], p[pru], base[pru]),
        "aporte de conducta y direccion": intervalo(y[pru], quien[pru], p[pru], sin_conducta[pru]),
    },
}

def exportar(t):
    """El valor de un nodo intermedio es el promedio de sus hojas según cuántos casos cayeron en cada una."""
    valor = t["value"].astype(float).copy()
    for i in range(len(t) - 1, -1, -1):
        if not t["is_leaf"][i]:
            a, b = t["left"][i], t["right"][i]
            valor[i] = (valor[a] * t["count"][a] + valor[b] * t["count"][b]) / (t["count"][a] + t["count"][b])
    return {
        "var": [-1 if h else int(v) for v, h in zip(t["feature_idx"], t["is_leaf"])], "corte": [float(c) for c in t["num_threshold"]],
        "izq": t["left"].tolist(), "der": t["right"].tolist(), "valor": [round(float(v), 6) for v in valor],
    }


modelo = {
    "nombre": "riesgo_bimestral", "version": "2026.12", "algoritmo": "Gradient boosting monótono (200 árboles)",
    "datos": resumen["datos"], "entrenado_con": "2024 y 2025", "umbrales": {"alto": round(alto, 4), "medio": round(medio, 4)},
    "medianas": med,
    "inicio": float(m._baseline_prediction.ravel()[0]),
    "arboles": [exportar(a[0].nodes) for a in m._predictors],
    "metricas_prueba": resumen["prueba_2026"]["boosting"],
}
ruta = AQUI.parent / "app" / "modelo.json"
ruta.write_text(json.dumps(modelo, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
SALIDA.mkdir(exist_ok=True)
(SALIDA / "metricas.json").write_text(json.dumps(resumen, ensure_ascii=False, indent=1), encoding="utf-8")

# El JSON debe dar lo mismo que scikit-learn
servido = Modelo(ruta)
for i in np.flatnonzero(pru)[::200]:
    assert abs(servido.predecir(filas[i])["probabilidad"] - p[i]) < 2e-3

np.savetxt(SALIDA / "prueba_2026.csv", np.column_stack([y[pru], base[pru], p[pru], sin_conducta[pru], p_log[pru]]), delimiter=",", header="riesgo,reglas,boosting,sin_conducta,logistica", comments="", fmt="%.4f")
print(json.dumps(resumen, ensure_ascii=False, indent=1))
