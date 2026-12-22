<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Api\V1\Nube\SuscripcionController;
use App\Http\Controllers\Concerns\RespondeJson;
use App\Http\Controllers\Controller;
use App\Servicios\Nube\Colegio;
use App\Servicios\Nube\Exportacion;
use App\Servicios\Nube\Plan;
use App\Support\Auditoria;
use App\Support\PerfilUsuario;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

/** "Planes y suscripción" del administrador (solo Cloud) */
class PlanController extends Controller
{
    use RespondeJson;

    public function show(): JsonResponse
    {
        return $this->json([
            'suscripcion' => Plan::estado(Colegio::codigo(), ahora: true),
            'uso' => Plan::uso(),
            'planes' => SuscripcionController::reenviar('GET', 'planes')->getData(true)['planes'],
        ]);
    }

    /** El colegio y su correo salen de la sesión, no del formulario */
    public function comprar(Request $request): JsonResponse
    {
        $d = SuscripcionController::validar($request, SuscripcionController::COMPRA + Arr::only(SuscripcionController::REGLAS, ['acepto']));
        $estado = Plan::estado(Colegio::codigo(), ahora: true);
        $r = SuscripcionController::reenviar('POST', 'compras', $d + [
            'colegio' => Colegio::codigo(),
            'institucion' => DB::table('institucion')->value('nombre'),
            'administrador' => PerfilUsuario::de($request->user()->load('rol'))['nombre_completo'],
            'correo' => $estado['correo'],
        ]);
        if ($r->isSuccessful()) {
            Auditoria::registrar('PEDIR_PLAN', 'suscripcion', null, ['plan' => $d['plan'], 'pedido' => $r->getData()->pedido]);
        }

        return $r;
    }

    public function exportar(Exportacion $exportacion): BinaryFileResponse
    {
        Auditoria::registrar('EXPORTAR_DATOS', 'institucion');

        return response()->download($exportacion->crear(), 'ayni-'.Colegio::codigo().'-'.now()->format('Ymd').'.zip', ['Content-Type' => 'application/zip'])->deleteFileAfterSend();
    }
}
