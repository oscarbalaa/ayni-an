<?php

namespace App\Http\Middleware;

use App\Exceptions\ErrorAcceso;
use App\Servicios\Nube\Colegio;
use App\Servicios\Nube\Plan;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Cloud: elige el esquema del colegio (cabecera X-Colegio) y aplica el estado de su plan */
class ResolverColegio
{
    /** Con el plan vencido solo se puede consultar, exportar, renovar y entrar o salir */
    private const CON_PLAN_VENCIDO = ['captcha', 'auth.*', 'admin.plan.*'];

    public function handle(Request $request, Closure $next): Response
    {
        if (! Colegio::esNube() || $request->routeIs('salud', 'nube.*', 'interno.*')) {
            return $next($request);
        }
        // Una imagen no puede enviar cabeceras: el logo lleva el código en la dirección
        $codigo = $request->header('X-Colegio') ?? $request->query('colegio');
        // Sin colegio elegido, el portal solo informa que esta es la versión Cloud
        if ($codigo === null && $request->routeIs('portal')) {
            return $next($request);
        }
        if (! Colegio::valido($codigo)) {
            throw new ErrorAcceso('Escribe el código de tu colegio.', 422, ['errores' => ['colegio' => ['Escribe el código de tu colegio.']]]);
        }
        $estado = Plan::estado($codigo) ?? throw new ErrorAcceso('No encontramos un colegio con ese código.', 404, ['errores' => ['colegio' => ['No encontramos un colegio con ese código.']]]);
        if ($estado['estado'] === 'ELIMINADO') {
            throw new ErrorAcceso('El espacio de este colegio fue eliminado.', 410, ['espacio_eliminado' => true, 'eliminado_en' => $estado['eliminado_en'] ?? $estado['eliminacion_en'], 'ultimo_dia_en' => $estado['ultimo_dia_en']]);
        }
        if ($estado['estado'] === 'VENCIDO' && ! $request->isMethodSafe() && ! $request->routeIs(...self::CON_PLAN_VENCIDO)) {
            throw new ErrorAcceso('Tu plan venció: el espacio está en modo de solo lectura. Renueva para volver a editar.', 403, ['plan_vencido' => true]);
        }
        Colegio::usar($codigo);

        return $next($request);
    }
}
