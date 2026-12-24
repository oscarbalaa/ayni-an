<?php

return [

    'version' => '1.0.0',

    // web: un colegio, sin planes. cloud: varios colegios, cada uno en su esquema y con su plan
    'modo' => env('AYNI_MODO', 'web'),

    // Cloud: colegio al que se entra sin escribir su código. Vacío: siempre se pide
    'colegio_directo' => env('AYNI_COLEGIO_DIRECTO') ?: null,

    // Microservicios. Sin dirección, AYNI trabaja solo: riesgo por reglas y archivos en la carpeta local
    'servicios' => [
        'ia' => env('AYNI_URL_IA', ''),
        'archivos' => env('AYNI_URL_ARCHIVOS', ''),
        'suscripciones' => env('AYNI_URL_SUSCRIPCIONES', ''),
    ],
    'clave_interna' => env('AYNI_CLAVE_INTERNA', ''),

    'seguridad' => [
        // RN-15: intentos fallidos antes del bloqueo
        'intentos_maximos' => 5,
        // Los administradores se bloquean por tiempo para que siempre haya quien desbloquee
        'bloqueo_admin_minutos' => 15,
        // RN-17: la sesión se cierra tras este tiempo sin actividad
        'sesion_inactividad_minutos' => 60,
        // RN-25: vigencia del enlace de recuperación
        'recuperacion_minutos' => 30,
    ],

    'asistencia' => [
        // RF-37: desde cuántas faltas en la semana se avisa al docente
        'aviso_faltas_semana' => 2,
    ],

    'archivos' => [
        // RN-26: tope de 10 MB (o el límite menor del hosting)
        'max_mb' => (int) env('AYNI_ARCHIVO_MAX_MB', 10),
        'material' => ['pdf', 'docx', 'pptx', 'xlsx', 'jpg', 'jpeg', 'png'],
    ],

    'captcha' => [
        'caracteres' => 'ABCDEFGHJKMNPQRSTUVWXYZ23456789',
        'longitud' => 5,
        'minutos' => 5,
        'fuente' => resource_path('fuentes/DejaVuSans-Bold.ttf'),
    ],

    // Peticiones por minuto a la API: por cuenta, y por IP sin sesión (cada pantalla hace de 5 a 10)
    'limite_api' => [
        'cuenta' => (int) env('AYNI_LIMITE_API', 300),
        'ip' => (int) env('AYNI_LIMITE_API_IP', 600),
    ],

    // Las pruebas E2E envían este secreto para no tener que leer el captcha. En el hosting solo
    // existe mientras corre la prueba de humo, con vencimiento (marca de tiempo Unix, máximo 2 horas).
    'secreto_e2e' => env('AYNI_SECRETO_E2E'),
    'secreto_e2e_hasta' => env('AYNI_SECRETO_E2E_HASTA'),

    // IP de los proxies propios (separadas por comas) para leer la IP real del visitante. Vacío = ninguno
    'proxies_confiables' => env('AYNI_PROXIES_CONFIABLES', ''),

];
