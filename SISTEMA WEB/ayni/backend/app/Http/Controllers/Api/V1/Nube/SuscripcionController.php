<?php

namespace App\Http\Controllers\Api\V1\Nube;

use App\Exceptions\ErrorAcceso;
use App\Http\Controllers\Controller;
use App\Servicios\Nube\Servicio;
use App\Support\Acceso;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

/** Registro y compras de la versión Cloud: valida y reenvía al servicio de suscripciones, que no está expuesto */
class SuscripcionController extends Controller
{
    public const REGLAS = [
        'institucion' => ['required', 'string', 'min:3', 'max:150'],
        'administrador' => ['required', 'string', 'min:3', 'max:100', "regex:/^[\p{L}' .-]+$/uD"],
        // También es su nombre de usuario (60 caracteres)
        'correo' => ['required', 'string', 'max:60', 'regex:/^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$/D'],
        'acepto' => ['accepted'],
    ];

    public const COMPRA = [
        'plan' => ['required', 'in:esencial,academico,institucional'],
        'comprobante' => ['required', 'in:BOLETA,FACTURA'],
        'ruc' => ['nullable', 'required_if:comprobante,FACTURA', 'regex:/^(10|15|17|20)\d{9}$/D'],
    ];

    public const MENSAJES = [
        'institucion.*' => 'El nombre de la institución tiene de 3 a 150 caracteres.',
        'administrador.*' => 'Escribe el nombre completo del administrador (solo letras).',
        'correo.max' => 'El correo no debe tener más de 60 caracteres.',
        'correo.*' => 'El correo debe tener el formato usuario@dominio.com.',
        'acepto.*' => 'Debes aceptar las condiciones para continuar.',
        'plan.*' => 'Elige un plan.',
        'comprobante.*' => 'Elige boleta o factura.',
        'ruc.required_if' => 'Escribe el RUC para la factura.',
        'ruc.*' => 'El RUC tiene 11 dígitos y empieza con 10, 15, 17 o 20.',
        'nombre.*' => 'Escribe tu nombre (3 a 120 caracteres).',
        'mensaje.*' => 'El mensaje no debe tener más de 500 caracteres.',
        'tipo.*' => 'El tipo de solicitud no es válido.',
        'token.*' => 'El enlace no es válido.',
        'resultado.*' => 'El resultado de la prueba no es válido.',
        'contrasena.confirmed' => 'Las contraseñas no coinciden.',
    ];

    public function planes(): JsonResponse
    {
        return self::reenviar('GET', 'planes');
    }

    public function solicitar(Request $r): JsonResponse
    {
        return self::reenviar('POST', 'solicitudes', self::validar($r, [
            'tipo' => ['required', 'in:PILOTO,DEMO,SOPORTE'], 'institucion' => self::REGLAS['institucion'], 'correo' => self::REGLAS['correo'],
            'nombre' => ['required', 'string', 'min:3', 'max:120'], 'mensaje' => ['nullable', 'string', 'max:500'],
        ]));
    }

    public function registrar(Request $r): JsonResponse
    {
        return self::reenviar('POST', 'registros', self::validar($r, self::REGLAS));
    }

    public function invitacion(Request $r): JsonResponse
    {
        return self::reenviar('POST', 'invitaciones/ver', self::validar($r, ['token' => ['required', 'string', 'between:20,100']]));
    }

    public function otraInvitacion(Request $r): JsonResponse
    {
        return self::reenviar('POST', 'invitaciones/reenviar', self::validar($r, ['token' => ['required', 'string', 'between:20,100']]));
    }

    /** Lo abre quien acepta a los colegios nuevos, desde el enlace de su correo */
    public function porAprobar(Request $r): JsonResponse
    {
        return self::reenviar('POST', 'invitaciones/ver?aprobar=1', self::validar($r, ['token' => ['required', 'string', 'between:20,100']]));
    }

    public function aprobar(Request $r): JsonResponse
    {
        return self::reenviar('POST', 'invitaciones/aprobar', self::validar($r, ['token' => ['required', 'string', 'between:20,100']]));
    }

    public function activar(Request $r): JsonResponse
    {
        $d = self::validar($r, ['token' => ['required', 'string', 'between:20,100'], 'contrasena' => ['min:12', ...Acceso::reglasContrasena('ADMIN', ''), 'confirmed']]);

        return self::reenviar('POST', 'invitaciones/activar', $d, 150);
    }

    public function comprar(Request $r): JsonResponse
    {
        return self::reenviar('POST', 'compras', self::validar($r, self::REGLAS + self::COMPRA));
    }

    public function compra(string $clave): JsonResponse
    {
        return self::reenviar('GET', "compras/{$clave}");
    }

    public function pagar(Request $r, string $clave): JsonResponse
    {
        return self::reenviar('POST', "compras/{$clave}/pago-simulado", self::validar($r, ['resultado' => ['required', 'in:aprobado,pendiente,rechazado']]));
    }

    public function reenviarInvitacion(string $clave): JsonResponse
    {
        return self::reenviar('POST', "compras/{$clave}/invitacion");
    }

    public static function validar(Request $r, array $reglas): array
    {
        $d = Validator::make($r->all(), $reglas, self::MENSAJES, ['contrasena' => 'la contraseña'])->validate();
        if (isset($d['acepto'])) {
            $d['acepto'] = true;
        }

        return $d;
    }

    public static function reenviar(string $metodo, string $ruta, array $datos = [], int $segundos = 20): JsonResponse
    {
        try {
            $r = Servicio::http('suscripciones', $segundos)->send($metodo, "/v1/{$ruta}", $datos ? ['json' => $datos] : []);
        } catch (ConnectionException) {
            throw new ErrorAcceso('El servicio de planes no está disponible. Inténtalo en unos minutos.', 503);
        }
        // 401 y 5xx son fallas nuestras, no de quien llena el formulario
        if ($r->status() === 401 || $r->serverError()) {
            throw new ErrorAcceso($r->serverError() ? ($r->json('mensaje') ?? 'El servicio de planes tuvo un problema.') : 'El servicio de planes tuvo un problema.', 502);
        }

        return response()->json($r->status() === 422 ? ['mensaje' => 'Los datos enviados no son válidos.'] : $r->json(), $r->status(), [], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    }
}
