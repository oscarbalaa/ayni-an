<?php

namespace App\Http\Middleware;

use App\Servicios\Nube\Colegio;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Symfony\Component\HttpFoundation\Response;

/** Un identificador por petición, igual en todos los servicios, y una línea de registro con su duración */
class Traza
{
    public function handle(Request $request, Closure $next): Response
    {
        $traza = (string) $request->header('X-Request-ID');
        $traza = preg_match('/^[\w-]{8,64}$/D', $traza) ? $traza : (string) Str::uuid();
        $request->attributes->set('traza', $traza);
        Log::withContext(['servicio' => 'academico', 'traza' => $traza]);

        $inicio = microtime(true);
        $respuesta = $next($request);
        $respuesta->headers->set('X-Request-ID', $traza);
        if ($request->is('api/*') && ! $request->routeIs('salud')) {
            // La ruta va sin sus valores: ni identificadores ni datos personales en el registro
            Log::info('peticion', ['metodo' => $request->method(), 'ruta' => $request->route()?->uri() ?? 'desconocida', 'estado' => $respuesta->getStatusCode(), 'ms' => round((microtime(true) - $inicio) * 1000, 1), 'colegio' => Colegio::codigo()]);
        }

        return $respuesta;
    }
}
