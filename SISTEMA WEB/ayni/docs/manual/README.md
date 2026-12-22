# Manuales de AYNI (fuente)

Cada módulo escribe aquí su parte. `e2e/manuales.mjs` (Módulo 15) los arma en Word y PDF en `1. INICIO/MANUAL/`, junto con la lista de verificación. El panel los abre con la opción `8`.

## Manual de instalación

| Sección | Archivo | Estado |
|---|---|---|
| Uso en la web | `instalacion.md` | ✅ M14 |
| Uso en local descargando desde el FTP | `instalacion.md` | ✅ M14 |
| Publicar en el hosting (equipo) | `instalacion.md` | ✅ M14 |
| Instalación local en Windows | `instalacion.md` | ✅ M1 |
| Instalación local en Linux | `instalacion.md` | ✅ M1 |
| El panel de control, opción por opción | `instalacion.md` | ✅ M1 |
| Respaldo y restauración | `instalacion.md` | ✅ M1 |
| Alternativa sin Docker (solo documentada) | `instalacion.md` | ✅ M15 |
| Problemas frecuentes | `instalacion.md` | ✅ M1 (se amplía en cada módulo) |
| Preguntas frecuentes | `instalacion.md` | ✅ M15 |

## Manual de usuario

Está completo en `usuario.md`, por capítulos: primeros pasos, estudiantes, docentes, acompañamiento, administración, versión Cloud, ayuda y tarjetas. Escribe para personas que no son técnicas: sin códigos de requisito ni nombres internos.

`e2e/manual-usuario.mjs` explica al inicio las marcas propias del archivo:

| Marca | Qué produce |
|---|---|
| `!!(pc/archivo){marcas="x,y x,y" hasta=900} Pie` y líneas `+ texto` | Captura en su marco, con números y su explicación. Las marcas se miden sobre la captura de 1280 de ancho |
| `!!par(a\|b) Pie` | Capturas una junto a otra |
| `> Piki:` · `> Tambo:` · `> Nota:` | Consejo, advertencia y nota |
| `P:` y `R:` | Pregunta y respuesta |
| `{{camino}}`, `{{tarjetas}}`… | Dibujos definidos en `manual-usuario.mjs` |

Con `--revisar` el armado falla si falta una captura, si una marca queda fuera de la imagen o si no coincide el número de marcas con el de explicaciones.

Las capturas de `capturas/` se generan con las pruebas E2E (`scripts/equipo/capturas.ps1`), en PC y celular, para que siempre coincidan con el sistema real.

## Armar los manuales (Módulo 15)

| Cómo | Qué hace |
|---|---|
| `scripts\equipo\manuales.ps1` | Regenera las capturas con las pruebas E2E (AYNI encendido) y arma los manuales. Con `-SinCapturas` usa las que ya hay |
| CI, en cada commit | Toma las capturas, arma los manuales y los deja en el artefacto **manuales** de la ejecución |
| CI, commit con `[manuales]` en el mensaje | Además devuelve las capturas y los manuales a la rama con un commit propio |

La letra Nunito Sans va en `fuentes/` y las ilustraciones salen de `frontend/src/assets`. `plantilla.docx` define los estilos del Word. La sección "Publicar en el hosting" y los problemas de publicación quedan fuera del manual entregado: son solo del equipo.

## Lista de verificación final (M13)

`../lista-de-verificacion.md`: el recorrido que imita la revisión del profesor (instalación, cada rol, seguridad, celular y accesibilidad). Se arma como `1. INICIO/MANUAL/Lista de verificación.pdf`.
