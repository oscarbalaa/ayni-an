"""Dibuja los gráficos de la IA desde los resultados guardados. Uso: python ia-graficos.py (requiere matplotlib)"""
import csv, json
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

AQUI = Path(__file__).parent
R = AQUI.parents[2] / "servicios/ia/entrenamiento/resultados"
AZUL, VERDE, AMARILLO, GRIS, TINTA = "#2a78d6", "#1baf7a", "#eda100", "#9a9994", "#0b0b0b"
plt.rcParams.update({"font.family": "Segoe UI", "font.size": 10, "axes.spines.top": False, "axes.spines.right": False, "axes.edgecolor": "#c9c8c2", "axes.labelcolor": "#52514e", "xtick.color": "#52514e", "ytick.color": "#52514e"})
coma = lambda v: f"{v:.3f}".replace(".", ",")
filas = list(csv.DictReader(open(R / "prueba_2026.csv")))
y = [float(f["riesgo"]) for f in filas]


def curva(col):
    # Agrupa empates: las reglas dan pocos valores distintos
    orden = sorted(zip((float(f[col]) for f in filas), y), reverse=True)
    vp = n = 0
    p, s, total = [], [], sum(y)
    for i, (v, r) in enumerate(orden):
        vp += r
        n += 1
        if i + 1 == len(orden) or orden[i + 1][0] != v:
            p.append(vp / n)
            s.append(vp / total)
    return s, p


m = json.load(open(R / "metricas.json", encoding="utf-8"))["prueba_2026"]
fig, ax = plt.subplots(figsize=(7, 4.2), dpi=200)
for col, nombre, clave, color in (("boosting", "Boosting monótono", "boosting", AZUL), ("logistica", "Regresión logística", "logistica", VERDE), ("reglas", "Motor de reglas v0", "reglas v0", AMARILLO)):
    s, p = curva(col)
    ax.plot(s[5 if col != "reglas" else 0:], p[5 if col != "reglas" else 0:], color=color, lw=2, label=f"{nombre} (PR-AUC {coma(m[clave]['pr_auc'])})")
ax.axhline(sum(y) / len(y), color=GRIS, lw=1)
ax.text(0.01, sum(y) / len(y) + 0.015, "Elegir al azar", color="#52514e", fontsize=9)
ax.set(xlabel="Sensibilidad: casos de riesgo detectados", ylabel="Precisión: avisos que se confirman", xlim=(0, 1), ylim=(0, 1.02))
ax.xaxis.set_major_formatter(lambda v, _: f"{v:.0%}"); ax.yaxis.set_major_formatter(lambda v, _: f"{v:.0%}")
ax.grid(color="#eceBe6", lw=0.8); ax.set_axisbelow(True)
ax.legend(frameon=False, loc="upper right", labelcolor=TINTA)
fig.text(0.01, 0.005, "Datos sintéticos, prueba de 2026: 5 208 evaluaciones, 539 casos.", fontsize=8, color="#52514e")
fig.tight_layout(rect=(0, 0.03, 1, 1)); fig.savefig(AQUI / "ia-curvas.png"); plt.close(fig)

t = json.load(open(R / "metricas.json", encoding="utf-8"))
barras = [("Motor de reglas v0", m["reglas v0"], GRIS), ("Regresión logística", m["logistica"], GRIS), ("Boosting sin conducta ni Dirección", m["boosting sin conducta ni direccion"], GRIS), ("Boosting monótono (en uso)", m["boosting"], AZUL),
          ("   semana 3", t["por_semana"]["3"], AZUL), ("   semana 5", t["por_semana"]["5"], AZUL), ("   semana 7", t["por_semana"]["7"], AZUL), ("   solo estudiantes nuevos", m["boosting, solo estudiantes nuevos"], AZUL)]
fig, ax = plt.subplots(figsize=(7, 3.6), dpi=200)
ax.barh([b[0] for b in barras], [b[1]["pr_auc"] for b in barras], color=[b[2] for b in barras], height=0.55)
for i, b in enumerate(barras):
    ax.text(b[1]["pr_auc"] + 0.008, i, coma(b[1]["pr_auc"]), va="center", color=TINTA, fontsize=9)
ax.invert_yaxis(); ax.set_xlim(0, 0.8); ax.xaxis.set_visible(False); ax.spines["bottom"].set_visible(False); ax.tick_params(axis="y", length=0)
ax.set_title("PR-AUC en 2026 (más alto es mejor)", loc="left", fontsize=10, color=TINTA)
fig.text(0.01, 0.005, "Datos sintéticos.", fontsize=8, color="#52514e")
fig.tight_layout(rect=(0, 0.03, 1, 1)); fig.savefig(AQUI / "ia-comparacion.png")

# --- Figuras del artículo: una columna, en serif y legibles en blanco y negro ---
A = json.load(open(R / "analisis.json", encoding="utf-8"))
plt.rcParams.update({"font.family": "Times New Roman", "font.size": 9, "axes.edgecolor": "#444444", "axes.labelcolor": "#111111", "xtick.color": "#111111", "ytick.color": "#111111", "axes.linewidth": 0.7})
dec = lambda n: lambda v, _: f"{v:.{n}f}".replace(".", ",")
fig, ax = plt.subplots(figsize=(3.4, 2.9), dpi=400)
for col, nombre, color, trazo in (("boosting", "Boosting monótono", "#14507d", "-"), ("logistica", "Regresión logística", "#3f8f6b", "--"), ("reglas", "Motor de reglas v0", "#b5651d", ":")):
    s, p = curva(col)
    k = 5 if col != "reglas" else 0
    ax.plot(s[k:], p[k:], color=color, ls=trazo, lw=1.4, label=nombre)
ax.axhline(sum(y) / len(y), color="#888888", lw=0.7)
ax.text(0.02, sum(y) / len(y) + 0.02, "azar", color="#555555", fontsize=8)
ax.set(xlabel="Sensibilidad", ylabel="Precisión", xlim=(0, 1), ylim=(0, 1.02))
ax.xaxis.set_major_formatter(dec(1)); ax.yaxis.set_major_formatter(dec(1))
ax.legend(frameon=False, loc="upper right", fontsize=8)
fig.tight_layout(pad=0.4); fig.savefig(AQUI / "art-curvas.png"); plt.close(fig)

fig, ax = plt.subplots(figsize=(3.4, 2.9), dpi=400)
ax.plot([0, 1], [0, 1], color="#888888", lw=0.7)
c = A["calibracion"]
ax.plot([x["estimada"] for x in c], [x["observada"] for x in c], color="#14507d", marker="o", ms=4, lw=1.2)
for x in c:
    if x["estimada"] > 0.12:
        ax.annotate(f"n = {x['n']}", (x["estimada"], x["observada"]), xytext=(5, -10), textcoords="offset points", fontsize=7.5, color="#333333")
ax.set(xlabel="Probabilidad estimada (media del tramo)", ylabel="Frecuencia observada", xlim=(0, 1.02), ylim=(0, 1.02))
ax.xaxis.set_major_formatter(dec(1)); ax.yaxis.set_major_formatter(dec(1))
fig.tight_layout(pad=0.4); fig.savefig(AQUI / "art-calibracion.png"); plt.close(fig)

nombres = {"promedio": "Promedios", "asistencia": "Asistencia", "conducta": "Incidencias", "tardanzas": "Tardanzas", "tendencia": "Tendencia de notas", "no_entregadas": "Tareas no entregadas", "direccion": "Llamadas a Dirección"}
fig, ax = plt.subplots(figsize=(3.4, 2.4), dpi=400)
v = A["peso_medio_por_senal"]
ax.barh([nombres[k] for k in v], [x["logit"] for x in v.values()], color="#14507d", height=0.55)
for i, x in enumerate(v.values()):
    ax.text(x["logit"] + 0.012, i, f"{x['logit']:.2f}".replace(".", ","), va="center", fontsize=8)
ax.invert_yaxis(); ax.set_xlim(0, 0.95); ax.tick_params(axis="y", length=0); ax.xaxis.set_major_formatter(dec(1))
ax.set_xlabel("Contribución media en valor absoluto (logit)")
fig.tight_layout(pad=0.4); fig.savefig(AQUI / "art-factores.png"); plt.close(fig)
