<?php

namespace App\Http\Middleware;

use App\Servicios\Nube\Colegio;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Rutas entre servicios: solo en Cloud y con la clave que comparten */
class ClaveInterna
{
    public function handle(Request $request, Closure $next): Response
    {
        abort_unless(Colegio::esNube(), 404);
        $clave = (string) config('ayni.clave_interna');
        abort_unless($clave !== '' && hash_equals($clave, (string) $request->header('X-Ayni-Clave')), 401);

        return $next($request);
    }
}
