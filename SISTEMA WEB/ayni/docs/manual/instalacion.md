# Manual de instalación de AYNI

## 1. Formas de usar AYNI

| Forma | Para quién | Qué se necesita |
|---|---|---|
| **Web** | Cualquier usuario | Un navegador. Dirección: https://ayni.ruta-practica.com/ |
| **Local** | Revisión del sistema en una PC | Descargar la carpeta del proyecto y usar el panel `1. INICIO/AYNI.bat` (Windows) o `AYNI.sh` (Linux) |

La versión local usa el mismo código y las mismas reglas de seguridad que la versión web.

### Uso en la web

1. Abre https://ayni.ruta-practica.com/ en cualquier navegador, también desde el celular con datos móviles. Siempre se abre con **HTTPS** (candado): si escribes `http://`, el servidor te lleva a la versión segura.
2. Pulsa **Ingresar** y elige tu acceso (estudiante o docente) o **Administración**. Los usuarios son los mismos de la demostración (`1. INICIO/CREDENCIALES.txt`):

   | Rol | Usuario | Contraseña | Entra por |
   |---|---|---|---|
   | Administrador | `cmedina` | `Ayni#2026` | Administración |
   | Docente que coordina el 3.º A | `41234567` | `Ayni#2026` | Ingresar → Docente |
   | Docente, tutora del 3.º B | `42345678` | `Ayni#2026` | Ingresar → Docente |
   | Estudiante (3.º B) | `E-2026-001` | `piki2026` | Ingresar → Estudiante |

3. En la web los correos de recuperación de contraseña se envían a la bandeja real del usuario, desde la cuenta de correo del proyecto.

Por seguridad, desde el navegador solo se ve el sistema: el servidor publica únicamente la parte visible (`backend/public`). El código, la configuración (`.env`), `vendor/`, `storage/`, `1. INICIO/` y los manuales no se pueden abrir desde la web; solo se descargan por FTP o SFTP.

### Uso en local descargando desde el FTP

La carpeta del sistema en el servidor (por FTP o SFTP) es **el mismo proyecto** que usa el equipo, listo para instalar:

1. Con **FileZilla** (o cualquier programa FTP), descarga la carpeta `grupo02` completa a tu PC, por ejemplo a `Documentos\grupo02`. La ruta puede tener espacios o tildes.
2. Abre `grupo02\1. INICIO` y haz doble clic en **`AYNI.bat`** (en Linux, `bash "1. INICIO/AYNI.sh"`).
3. Elige **`1`** y sigue la sección 3 (Windows) o 4 (Linux). No hay que cambiar nada: el panel **ignora la configuración del servidor** que vino en la copia (`backend/.env`, `vendor/` y la compilación para `/grupo02/`) y arma la suya propia, con su base de datos local y los datos de demostración.

## 2. Requisitos de la PC (versión local)

| Requisito | Mínimo | Recomendado |
|---|---|---|
| Sistema | Windows 10 22H2 de 64 bits · Linux de 64 bits | Windows 11 |
| Memoria RAM | 4 GB | 8 GB |
| Disco libre | 8 GB | 15 GB |
| Virtualización | Activada en la BIOS (Intel VT-x / AMD-V) | — |
| Internet | Solo en la primera instalación (~2 GB) | — |

No hace falta instalar PHP, PostgreSQL, Python, Node ni ningún otro programa: el sistema corre dentro de **Docker** y el panel lo instala si falta.

## 3. Instalación en Windows

1. Copia o descarga la carpeta `ayni` en cualquier ubicación (por ejemplo, Documentos). La ruta puede tener espacios o tildes.
2. Abre la carpeta **`1. INICIO`** y haz doble clic en **`AYNI.bat`**.
   - Si aparece **"Windows protegió su PC"**, pulsa **Más información → Ejecutar de todas formas**. Ocurre porque el archivo viene de otra PC.
3. En el menú escribe **`1`** y presiona Enter. El panel:
   1. revisa la PC (Windows, RAM, disco, virtualización);
   2. instala **WSL2** si falta (pide permiso de administrador y reiniciar);
   3. instala **Docker Desktop** si falta, desde la fuente oficial. Al terminar, **abre Docker Desktop y acepta sus términos**; luego vuelve a elegir `1`;
   4. crea la configuración local y las credenciales;
   5. construye AYNI (la primera vez tarda entre 5 y 15 minutos);
   6. prepara la base de datos con los datos por defecto;
   7. verifica que todo funcione y lo muestra con `[OK]`.
4. Abre el sistema con la opción **`3`** o **`6`**: http://localhost:5173.

## 4. Instalación en Linux

```bash
cd ruta/de/ayni
bash "1. INICIO/AYNI.sh"
```

Elige **`1`**. Si falta Docker, el panel ofrece instalar Docker Engine con el instalador oficial (pide la contraseña de `sudo`). Después de instalarlo, cierra sesión y vuelve a entrar para usar Docker sin `sudo`.

Cada opción también se puede ejecutar directamente:

```bash
bash "1. INICIO/AYNI.sh" encender
```

## 5. El panel de control, opción por opción

| N.° | Opción | Qué hace |
|---|---|---|
| 1 | Instalar lo necesario | Instalación completa (sección 3). Se puede repetir sin perder datos |
| 2 | Verificar requisitos y dependencias | Revisa PC, Docker, puertos, servicios, API, base de datos y web. Cada punto sale con `[OK]` o `[X]` y la forma de arreglarlo |
| 3 | Encender AYNI | Abre Docker Desktop si está cerrado, reconstruye AYNI si la carpeta se actualizó, enciende los servicios, espera a que respondan y abre el navegador |
| 4 | Pausar | Detiene AYNI sin borrar datos |
| 5 | Reiniciar | Reinicia todos los servicios |
| 6 | Abrir AYNI en el navegador | Abre http://localhost:5173 |
| 7 | Ver credenciales | Abre `CREDENCIALES.txt` en el Bloc de notas |
| 8 | Abrir los manuales | Abre el manual de usuario y el de instalación en PDF (carpeta `1. INICIO/MANUAL`) |
| 9 | Abrir Adminer | Abre la base de datos en http://localhost:8080 (usuario y clave en la opción 7) |
| 10 | Ejecutar todas las pruebas | Corre las pruebas automáticas (backend, frontend, navegador en PC y celular, y panel) y abre un reporte HTML |
| 11 | Ver estado de los servicios | Lista los servicios y si están en marcha |
| 12 | Ver registros en vivo | Abre otra ventana con los registros de los servicios |
| 13 | Ver correos enviados | Abre la bandeja de prueba, donde llegan los correos que el sistema envía en local |
| 14 | Reiniciar la BD con datos por defecto | Borra los datos y carga los datos de demostración. Pide confirmar |
| 15 | Crear respaldo | Guarda la base de datos en `respaldos/ayni_AAAA-MM-DD_HHMMSS.sql` |
| 16 | Restaurar un respaldo | Reemplaza la base de datos por un respaldo elegido. Pide confirmar |

**Servicios que levanta el panel:**

| Servicio | Dirección | Acceso desde |
|---|---|---|
| AYNI (web + API) | http://localhost:5173 | Esta PC y la red local (celular en la misma Wi-Fi) |
| Adminer | http://localhost:8080 | Solo esta PC |
| Bandeja de correos | http://localhost:8025 | Solo esta PC |
| PostgreSQL | 127.0.0.1:5433 | Solo esta PC |

Si un puerto está ocupado por otro programa, el panel propone uno libre y actualiza `CREDENCIALES.txt`.

## 6. Datos por defecto

Al instalar, AYNI carga un **colegio de demostración** ("IEP El Señor es mi Pastor") con personas ficticias:
- 2 administradores, 15 docentes (uno coordina el 3.º A y otra coordina primaria) y unos 150 estudiantes;
- 12 aulas (primaria 1.º–6.º de sección única; secundaria 1.º A, 2.º A, 3.º A, 3.º B, 4.º A y 5.º A);
- horarios sin cruces, asistencia, evaluaciones, entregas, notas e incidencias.

Las fechas se calculan a partir del **día de la instalación**: siempre hay un bimestre en curso y los anteriores ya están cerrados. Los usuarios y contraseñas están en `CREDENCIALES.txt` (opción `7`).

La opción `14` vuelve a cargar estos datos desde cero, con las fechas de ese día.

## 7. Respaldo y restauración

- **Crear:** opción `15`. El archivo `.sql` queda en la carpeta `respaldos`.
- **Restaurar:** opción `16`. Muestra la lista de respaldos (el más reciente primero), pide el número y confirmación.
- **Usar un respaldo de otra PC:** copia el `.sql` dentro de la carpeta `respaldos` y usa la opción `16`.

## 8. Alternativa sin Docker (solo documentada)

El panel y las pruebas usan Docker: es la forma recomendada y la única que el equipo prueba en cada cambio. Si una PC no puede usar Docker (por ejemplo, sin virtualización), AYNI también funciona con los programas instalados a mano, igual que en un servidor. Sin los microservicios, el riesgo se calcula por reglas y los archivos se guardan en la carpeta local.

**Programas:**

| Programa | Versión |
|---|---|
| PHP | 8.1 con las extensiones `pdo_pgsql`, `mbstring`, `zip`, `xmlreader`, `gd`, `intl`, `bcmath`, `exif`, `fileinfo` y `openssl` |
| Composer | 2 |
| PostgreSQL | 18 |
| Node.js | 22 (solo para compilar la parte visual) |
| Servidor web | Apache 2.4 con `mod_rewrite` y `mod_headers` (por ejemplo, XAMPP con PHP 8.1) |

**Pasos** (desde la carpeta del proyecto):

1. Crea una base de datos vacía en UTF-8 y un usuario con permisos sobre ella.
2. Instala las dependencias de Laravel:
   ```bash
   cd backend
   composer install --no-dev --optimize-autoloader
   ```
3. Copia `backend/.env.example` como `backend/.env` y completa `APP_URL` (la dirección donde se abrirá) y `DB_DATABASE`, `DB_USERNAME` y `DB_PASSWORD`. Para ver los correos sin un servidor de correo, deja `MAIL_MAILER=log`: quedan en `backend/storage/logs`. Deja `APP_DEBUG=false`.
4. Genera la clave y prepara la base de datos con los datos de demostración:
   ```bash
   php artisan key:generate
   php artisan ayni:preparar-bd
   ```
5. Compila la parte visual y cópiala a `backend/public`. Si el sistema no estará en la raíz del servidor, indica su carpeta en `AYNI_BASE`:
   ```bash
   cd ../frontend
   npm ci
   AYNI_BASE=/ npm run build
   cp -r dist/. ../backend/public/
   ```
   En Windows (PowerShell): `$env:AYNI_BASE='/'; npm run build; Copy-Item dist\* ..\backend\public -Recurse -Force`.
6. Apunta Apache a la **carpeta del proyecto** (la que tiene el `.htaccess` de la raíz), con `AllowOverride All`. El `.htaccess` envía todo a `backend/public` y bloquea lo privado, igual que en el hosting.
7. Da permiso de escritura al servidor web sobre `backend/storage` y `backend/bootstrap/cache`.

Sin Docker no están el panel, Adminer ni la bandeja de correos de prueba: los respaldos se hacen con `pg_dump`.

## 9. Publicar la versión web en un VPS (solo el equipo)

Pensado para un VPS nuevo con **Ubuntu 24.04** (Hostinger KVM 1: 1 vCPU, 4 GB de RAM, 50 GB de disco). Todo corre con Docker Compose y las mismas imágenes de la instalación local.

1. En el DNS del dominio crea un registro `A` con la IP del VPS y espera a que responda (`ping tu-dominio`).
2. Entra por SSH como `root` y ejecuta:
   ```bash
   git clone <dirección-del-repositorio> /opt/ayni
   cd "/opt/ayni/SISTEMA WEB/ayni"
   bash despliegue/vps/instalar.sh tu-dominio
   ```
   El script instala Docker, activa el cortafuegos (solo SSH, 80 y 443), crea 2 GB de memoria de intercambio, genera claves únicas en `.env.vps`, construye las imágenes, enciende los servicios con **HTTPS automático**, carga los datos sintéticos del colegio y programa el respaldo diario.
3. Los accesos quedan en `ACCESOS_VPS.txt`, solo en el servidor. Ahí está también la entrada del docente a la base de datos: `https://tu-dominio/bd/`.
4. Para enviar correos reales completa `CORREO_USUARIO` y `CORREO_CLAVE` en `.env.vps` y repite el paso 2 (sin `git clone`).

| Tarea | Comando (en la carpeta del proyecto) |
|---|---|
| Publicar una versión nueva | `git pull && bash despliegue/vps/instalar.sh` |
| Respaldar ahora | `bash despliegue/vps/respaldar.sh` |
| Restaurar | `bash despliegue/vps/respaldar.sh restaurar respaldos/<fecha>` |
| Ver los registros | `docker compose --env-file .env.vps -f docker-compose.yml -f docker-compose.vps.yml logs -f --tail 100` |

### En un servidor con Coolify que ya tiene otros sistemas

`instalar.sh` es solo para un VPS vacío: ocupa los puertos 80 y 443 y cambia el cortafuegos. Con Coolify se usa `docker-compose.coolify.yml`, que no publica puertos.

1. Crea un proyecto aparte y un recurso **Docker Compose** con el archivo `/docker-compose.coolify.yml` (raíz del repositorio) y el directorio base `/`.
2. Define la variable `AYNI_DOMINIO`. Coolify genera las claves (`SERVICE_PASSWORD_*` y `SERVICE_REALBASE64_APP`) y las muestra en **Environment Variables**.
3. Asigna el dominio solo al servicio `entrada`, puerto 80, y despliega.
4. Carga el colegio en el contenedor `app`: `php backend/artisan ayni:cargar-colegio --clave='<contraseña inicial>'`.
5. Crea el usuario del docente ejecutando `despliegue/coolify/docente.sql` en el contenedor `bd`.

| Acceso del docente | Dirección | Alcance |
|---|---|---|
| Base de datos | `https://<dominio>/bd/` | Datos de AYNI; no puede crear ni borrar tablas |
| Código | `https://<dominio>/codigo/` | Ver y descargar |

En las dos direcciones entra con `docente` y `SERVICE_PASSWORD_DOCENTE`. No le des la cuenta de Coolify ni SSH: desde ahí se ven los demás sistemas.

## 10. Publicar la versión Cloud en Google Cloud y AWS (solo el equipo)

Google Cloud ejecuta el sistema y AWS guarda los archivos. Primero va Google Cloud, porque AWS necesita saber qué cuenta va a entrar. El guion se puede repetir: crea lo que falta y actualiza lo demás.

**1. Google Cloud (aplicación, IA, suscripciones, archivos y base de datos).** Crea un proyecto con facturación, abre **Cloud Shell**, clona el repositorio, entra a `SISTEMA WEB/ayni` y ejecuta:
```bash
cp despliegue/gcp/config.ejemplo .env.gcp
nano .env.gcp        # proyecto, correo y contraseña del colegio de demostración
bash despliegue/gcp/desplegar.sh
```
La primera vez tarda más porque crea Cloud SQL. Al final verifica el estado e imprime la dirección pública. Hasta el paso 3 los archivos quedan en Cloud Storage.

**2. AWS (bucket y permiso).** En la consola de AWS:

1. Crea en **S3** un bucket privado, con el acceso público bloqueado.
2. En Cloud Shell de Google, copia el identificador de la cuenta que entrará a S3: `gcloud iam service-accounts describe ayni-archivos@<proyecto>.iam.gserviceaccount.com --format='value(uniqueId)'`
3. En **CloudFormation**, crea una pila llamada `ayni-rol-google` con la plantilla `despliegue/aws/rol-google.yaml`. Pide el nombre del bucket y ese identificador.
4. Copia el valor `RolArn` de la pestaña **Salidas**.

No se crean ni se guardan claves de acceso de AWS.

**3. Unir las dos nubes.** Completa `S3_BUCKET` y `AWS_ROL_GOOGLE` en `.env.gcp` y repite `bash despliegue/gcp/desplegar.sh`. Después sube un logo en AYNI: el archivo debe aparecer en el bucket.

> Si vuelves a ejecutar el guion sin esos dos valores, los archivos regresan a Cloud Storage.

**4. Práctica de Kubernetes (GKE).**
```bash
bash despliegue/gcp/gke.sh crear     # al terminar muestra pods, deployments y services
bash despliegue/gcp/gke.sh borrar    # el clúster cobra mientras existe
```
Sin cuenta de nube, `bash despliegue/k8s/local.sh crear` hace la misma práctica con k3s dentro de Docker.

**Volver a una versión anterior** en Cloud Run no necesita reconstruir nada:
```bash
gcloud run revisions list --service ayni --region us-central1
gcloud run services update-traffic ayni --region us-central1 --to-revisions <revisión>=100
```

## 11. Monitoreo

- **Local o VPS:** `docker compose -f docker-compose.yml -f docker-compose.observabilidad.yml up -d` (en el VPS agrega `--env-file .env.vps` y `-f docker-compose.vps.yml`). El panel de Grafana queda en http://localhost:3000; en un VPS se abre con un túnel: `ssh -L 3000:127.0.0.1:3000 root@tu-dominio`.
- **Google Cloud:** Cloud Monitoring → Dashboards → **AYNI Cloud**. Las alertas llegan al correo `CORREO_ALERTAS`.
