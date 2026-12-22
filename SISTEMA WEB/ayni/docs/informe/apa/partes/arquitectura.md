## Un solo código, dos versiones

AYNI se distribuye en dos versiones que comparten el código, las pruebas y las imágenes de contenedor. La versión se elige con una variable de entorno, `AYNI_MODO`, y no con ramas distintas del repositorio. La versión **web** atiende a un colegio que administra su propio servidor y se instala en un VPS con Docker Compose. La versión **Cloud** atiende a varios colegios que contratan un plan y reparte sus componentes entre Google Cloud y Amazon Web Services (AWS). La @t:versiones compara ambas.

Tabla (versiones): Diferencias entre la versión web y la versión Cloud
Anchos: 1.3,2.6,2.8
| Aspecto | Versión web | Versión Cloud |
|---|---|---|
| Destinatario | Un colegio con servidor propio | Varios colegios por suscripción |
| Infraestructura | VPS Hostinger KVM 1 en São Paulo, con Docker Compose | Google Cloud como nube principal y AWS como segunda nube |
| Microservicios | Académico, IA y archivos | Académico, IA, archivos y suscripciones |
| Base de datos | PostgreSQL 18 en un contenedor, un esquema | Cloud SQL para PostgreSQL 18, un esquema por colegio |
| Archivos | Volumen de Docker | Bucket privado de Amazon S3 |
| Planes y pagos | No tiene | Gratis, Esencial, Académico e Institucional, con pago simulado |
| Identidad del colegio | Configurable | Configurable y distinta en cada colegio |

Mantener un solo código tiene una consecuencia práctica: una corrección llega a las dos versiones y cada cambio debe pasar las pruebas de ambas. El costo es que algunas funciones, como los planes, deben ocultarse por completo en la versión web. Esa regla está cubierta por pruebas propias, para que un colegio con servidor propio nunca vea una pantalla de pagos.

## Arquitectura de la versión Cloud

La @f:arq-nube muestra los componentes de la versión Cloud y la forma en que se comunican. Google Cloud ejecuta el servicio académico, el de inteligencia artificial y el de suscripciones, y aloja la base de datos. AWS ejecuta el servicio de archivos y guarda los objetos. Las flechas continuas son peticiones síncronas; las discontinuas, tareas de apoyo como la entrega de imágenes, la lectura de secretos y el envío de registros.

El navegador habla únicamente con el servicio académico. Este entrega la aplicación React, expone la API `/api/v1` y, antes de llamar a otro servicio, valida la sesión, el rol, el colegio y el estado del plan. Cumple así el papel de punto de entrada o *API Gateway*. Se evaluó agregar un producto específico para esa función y se descartó, porque habría sumado un componente que administrar sin aportar una validación que el servicio académico no hiciera ya.

![Arquitectura de la versión Cloud en Google Cloud y AWS](diagramas/arquitectura-nube.png){arq-nube horizontal}
Nota: Elaboración propia. Los servicios de IA y de suscripciones son privados: solo la cuenta de servicio del académico puede invocarlos.

## Arquitectura de la versión web

La versión web concentra los mismos servicios en un servidor virtual, como se observa en la @f:arq-web. Caddy es el único proceso con puertos abiertos a Internet: obtiene y renueva el certificado HTTPS y reenvía las peticiones al servicio académico. La base de datos y los microservicios solo existen en la red interna de Docker.

![Arquitectura de la versión web en un servidor virtual](diagramas/arquitectura-web.png){arq-web}
Nota: Elaboración propia. Prometheus y Grafana son opcionales, porque el servidor tiene 4 GB de memoria.

## Comunicación entre servicios

La comunicación es síncrona, por HTTP y JSON, con un tiempo límite de conexión de tres segundos y un límite total que depende de la operación: diez segundos por defecto y veinte para una evaluación del colegio completo. No se utilizan colas de mensajes. La decisión se tomó después de medir el caso más pesado, el recálculo del riesgo de los 535 estudiantes del colegio piloto, que se resuelve en una sola petición de unos ocho segundos. La única tarea programada es el aviso de vencimiento de los planes, que Cloud Scheduler ejecuta una vez al día.

Todas las llamadas internas pasan por una misma clase, que agrega la dirección, la clave compartida, la traza y los tiempos límite. En Cloud Run añade además un token de identidad que entrega la propia plataforma, por lo que no existe ninguna credencial guardada para ese fin:

```
// backend/app/Servicios/Nube/Servicio.php
$http = Http::baseUrl($url)->acceptJson()
    ->connectTimeout(3)->timeout($segundos)
    ->withHeaders([
        'X-Ayni-Clave' => (string) config('ayni.clave_interna'),
        'X-Request-ID' => (string) request()->attributes->get('traza'),
    ]);
```

## Separación de los colegios

En la versión Cloud cada colegio ocupa su propio esquema de PostgreSQL, llamado `c_` seguido de su código. El código viaja en la cabecera `X-Colegio`; un *middleware* comprueba que el colegio exista y que su plan esté vigente, y fija el esquema de la conexión antes de que se ejecute cualquier consulta. Ninguna consulta de la aplicación menciona el nombre de otro esquema:

```
// backend/app/Servicios/Nube/Colegio.php
/** Desde aquí toda consulta va al esquema del colegio y a ningún otro */
public static function usar(string $codigo): void
{
    abort_unless(self::valido($codigo), 422);
    config(['database.connections.pgsql.search_path' => self::esquema($codigo)]);
    DB::purge('pgsql');
    self::$codigo = $codigo;
}
```

La @t:multitenencia resume por qué se eligió esta alternativa. El argumento decisivo fue la consecuencia de un error: con una columna `colegio_id`, un filtro olvidado muestra datos de menores de otro colegio; con un esquema por colegio, la misma equivocación produce un error y no una filtración.

Tabla (multitenencia): Alternativas para separar los datos de cada colegio
Anchos: 1.5,1.8,2.2,1.6
| Alternativa | Ventaja | Desventaja | Decisión |
|---|---|---|---|
| Una base de datos por colegio | Aislamiento máximo | Costo fijo por colegio; muchas conexiones | Descartada por costo |
| Un esquema por colegio | Aislamiento por diseño; una sola instancia; se respalda y se borra por colegio | Las migraciones se aplican esquema por esquema; límite práctico de cientos de colegios | Elegida |
| Una columna `colegio_id` | La más barata y sencilla de operar | Un filtro olvidado expone datos ajenos | Descartada por riesgo |
