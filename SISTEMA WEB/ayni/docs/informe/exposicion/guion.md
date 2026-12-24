# Guion de la exposición final: 20 minutos

El texto completo de cada diapositiva está en las notas de `AYNI_Exposicion_Final.pptx`.

| Tiempo | N.º | Diapositiva | Habla | Dura |
|---|---|---|---|---|
| 0:00 | 1 | Portada | Sofía | 0:30 |
| 0:30 | 2 | El colegio junta los datos tarde | Sofía | 1:15 |
| 1:45 | 3 | AYNI une las señales | Sofía | 1:00 |
| 2:45 | 4 | Nicho y planes | Sofía | 1:45 |
| 4:30 | 5 | Web y Cloud, comparadas | Oscar | 1:30 |
| 6:00 | 6 | **En vivo: versión web** | Sebastián | 3:30 |
| 9:30 | 7 | **En vivo: versión Cloud** | José | 3:00 |
| 12:30 | 8 | Dos nubes, un solo sistema | Oscar | 0:50 |
| 13:20 | 9 | Publicado y comprobado en cada plataforma | Oscar | 0:40 |
| 14:00 | 10 | Resultados de la IA | Jerson | 2:00 |
| 16:00 | 11 | Seguridad, pruebas y **alerta en vivo** | Sebastián | 1:45 |
| 17:45 | 12 | Costos y migración | Oscar | 1:15 |
| 19:00 | 13 | Cierre | Jerson y Sofía | 1:00 |
| **20:00** | | **Fin** | | **20:00** |

## Una hora antes

1. `MINIMO=1` en `.env.gcp` y volver a desplegar, para que Cloud Run no arranque en frío.
2. Abrir en la laptop, ya con la sesión iniciada: docente y administrador de la versión web, la portada Cloud, el Colegio Demo AYNI, el correo, el panel de monitoreo, la consola de Google Cloud y la carpeta del bucket en Amazon S3. Entrar una vez con cada cuenta, para confirmar las claves.
3. Probar que el logo sube en el Colegio Demo AYNI y que aparece en S3, dentro de `c_demo`. Las solicitudes de colegios nuevos llegan al correo del administrador de AYNI; revisar también Spam. Amazon SES está en modo de prueba, así que a otros correos el enlace se les comparte desde la página de aprobación.
4. Recalcular el riesgo una vez en cada versión.
5. Copiar en un bloc de notas los datos de la compra. RUC de prueba: `20123456789`.
6. Desactivar las notificaciones y conectar el cargador.
7. Encender el monitoreo en la laptop y tener lista, en una terminal, la orden que apaga la IA: `docker stop ayni-ia-1`. Para encenderla: `docker start ayni-ia-1`.
8. No cambiar nada del sistema desde este momento.

## Reglas durante la exposición

- **A las 14:00 en punto José apaga la IA** en la versión web de la laptop. La alerta tarda cerca de 1 minuto 45 en llegar y Sebastián la muestra a las 16:00.
- Una persona lleva el reloj y avisa a los 6:00, 12:30, 16:00 y 19:00.
- Si algo no carga en 10 segundos, se sigue con la captura de la diapositiva.
- Si van atrasados, se acorta la diapositiva 12, nunca la demostración.
- No se muestran contraseñas, archivos `.env` ni la pantalla de secretos.

## Si una dirección no responde

La demostración se hace con las dos versiones encendidas en la laptop y se dice así, sin rodeos: "esto corre en contenedores, con el mismo código que está publicado en Google Cloud y AWS". En la versión local los archivos quedan en el disco del contenedor, no en S3: en la diapositiva 7 se omite esa frase.

Para encender las dos a la vez se necesitan unos 2 GB de memoria libre: cerrar Teams, los navegadores que no se usen y SQL Server.

## Preguntas probables

| Pregunta | Respuesta corta | Quién |
|---|---|---|
| ¿Los datos son reales? | No, son sintéticos. Falta un piloto con autorización de los padres | Jerson |
| ¿Por qué PR-AUC y no exactitud? | Solo el 10 % está en riesgo: decir "nadie" ya daría 90 % de exactitud | Jerson |
| ¿La conducta mejora el modelo? | No se pudo demostrar: el intervalo incluye el cero | Jerson |
| ¿Cómo se explica una predicción? | Cada factor aporta puntos y la suma da la diferencia con el caso promedio | Jerson |
| ¿Por qué tres microservicios y no uno por tabla? | Se separó lo que tiene un motivo: otra tecnología, otro almacén u otro ciclo de vida | Oscar |
| ¿Por qué AWS? | S3 es el estándar que imitan los demás, cuesta centavos y acepta la identidad de Google sin guardar claves | Oscar |
| ¿Qué pasa si se cae una nube? | Sin AWS no se suben ni bajan archivos, pero notas, asistencia y alertas siguen. Sin Google Cloud se detiene la versión Cloud; la web del VPS sigue | Oscar |
| ¿Es multicloud? | Sí, real: Google Cloud ejecuta el sistema y AWS guarda los archivos del mismo producto. El VPS es otra instalación y GitHub, un servicio auxiliar | Oscar |
| ¿Cómo entra Google a AWS sin clave? | Un rol de IAM confía solo en la cuenta del servicio de archivos y le da una credencial de una hora | Oscar |
| ¿Probaron otra distribución? | Sí, una copia completa en un servidor de AWS. Costaba unos 70 dólares al mes y no integraba las nubes; se detuvo | Oscar |
| ¿Qué falta en lo publicado? | El correo, la carga con varios usuarios y las alertas en el VPS | Oscar |
| ¿Por qué Cloud Run y no GKE en producción? | Carga baja y con picos: Cloud Run baja a cero | Oscar |
| ¿Cómo separan a los colegios? | Un esquema de PostgreSQL por colegio; un token no sirve en otro | Sebastián |
| ¿Y si la IA falla? | Se usan las reglas y la pantalla lo dice | Sebastián |
| ¿Dónde están las contraseñas? | En Secret Manager y en Coolify, fuera del repositorio. Para AWS no hay claves guardadas | Sebastián |
| ¿El pago es real? | No: es una simulación y no hay dónde escribir una tarjeta | Sofía |
| ¿Cómo vuelven atrás? | Revisión anterior en Cloud Run; en el VPS se publica la versión previa | Oscar |
| ¿Qué limitación técnica tienen? | Laravel 10 ya no recibe parches; se debe actualizar | Sebastián |
