<?php

namespace App\Http\Middleware;

use App\Servicios\Nube\Colegio;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Planes, compras y registro no existen en la versión web */
class SoloNube
{
    public function handle(Request $request, Closure $next): Response
    {
        abort_unless(Colegio::esNube(), 404);

        return $next($request);
    }
}
