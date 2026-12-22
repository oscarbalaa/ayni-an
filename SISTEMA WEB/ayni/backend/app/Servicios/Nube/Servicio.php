<?php

namespace App\Servicios\Nube;

use Illuminate\Http\Client\PendingRequest;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;

/** Cliente de los microservicios: dirección, clave interna, traza y tiempo límite */
class Servicio
{
    public static function activo(string $nombre): bool
    {
        return (string) config("ayni.servicios.{$nombre}") !== '';
    }

    public static function http(string $nombre, int $segundos = 10): PendingRequest
    {
        $url = rtrim((string) config("ayni.servicios.{$nombre}"), '/');
        $http = Http::baseUrl($url)->acceptJson()->connectTimeout(3)->timeout($segundos)->withHeaders([
            'X-Ayni-Clave' => (string) config('ayni.clave_interna'),
            'X-Request-ID' => (string) request()->attributes->get('traza'),
        ]);

        return str_ends_with((string) parse_url($url, PHP_URL_HOST), '.run.app') ? $http->withToken(self::identidad($url)) : $http;
    }

    /** Cloud Run solo atiende a la cuenta de servicio autorizada: el token lo entrega Google, no hay claves guardadas */
    private static function identidad(string $url): string
    {
        return Cache::remember('ayni:identidad:'.$url, 3000, fn () => Http::withHeaders(['Metadata-Flavor' => 'Google'])->timeout(5)
            ->get('http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/identity', ['audience' => $url])->throw()->body());
    }
}
