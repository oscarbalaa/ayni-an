<?php

namespace App\Servicios\Nube;

use App\Exceptions\ErrorAcceso;
use App\Support\Calendario;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

/** Plan del colegio y sus cupos. Solo en Cloud: la versión web no tiene planes ni límites */
class Plan
{
    /** Estado que informa el servicio de suscripciones; se recuerda un minuto. Null = el colegio no existe */
    public static function estado(string $codigo, bool $ahora = false): ?array
    {
        $clave = "ayni:plan:{$codigo}";
        $guardado = Cache::get($clave);
        if (! $ahora && $guardado && $guardado['hasta'] > time()) {
            return $guardado['estado'];
        }
        try {
            $r = Servicio::http('suscripciones')->get("/v1/colegios/{$codigo}");
        } catch (ConnectionException) {
            $r = null;
        }
        if ($r?->status() === 404) {
            return null;
        }
        if (! $r?->successful()) {
            // Suscripciones caído: el colegio sigue trabajando con lo último que se supo
            return $guardado['estado'] ?? throw new ErrorAcceso('No pudimos comprobar el plan de tu colegio. Inténtalo en unos minutos.', 503);
        }
        Cache::forever($clave, ['hasta' => time() + 60, 'estado' => $r->json()]);

        return $r->json();
    }

    public static function limite(string $que): ?float
    {
        $codigo = Colegio::codigo();
        $valor = $codigo ? self::estado($codigo)['plan'][$que] ?? null : null;

        return $valor === null ? null : (float) $valor;
    }

    /** @return array{estudiantes: int, aulas: int, bytes: int, predicciones: int} */
    public static function uso(): array
    {
        $periodo = Calendario::periodoEnCurso()?->id;

        return [
            'estudiantes' => DB::table('matricula')->where('periodo_id', $periodo)->where('estado', 'ACTIVA')->count(),
            'aulas' => DB::table('aula')->where('periodo_id', $periodo)->count(),
            'bytes' => (int) DB::table('archivo')->sum('tamano_bytes'),
            'predicciones' => DB::table('uso_prediccion')->where('created_at', '>=', now()->startOfMonth())->count(),
        ];
    }

    /** Cuántas predicciones quedan este mes; null = sin límite */
    public static function prediccionesLibres(): ?int
    {
        $limite = self::limite('predicciones');

        return $limite === null ? null : max(0, (int) $limite - self::uso()['predicciones']);
    }

    public static function exigirEstudiante(): void
    {
        self::exigir('estudiantes', self::uso()['estudiantes'] + 1, fn ($n) => "Tu plan admite hasta {$n} estudiantes activos. Amplía tu plan para matricular a más.");
    }

    public static function exigirAula(): void
    {
        self::exigir('aulas', self::uso()['aulas'] + 1, fn ($n) => 'Tu plan admite '.($n === 1 ? '1 salón' : "{$n} salones").'. Contrata un plan para crear otro.');
    }

    public static function exigirEspacio(int $bytes): void
    {
        self::exigir('gb', (self::uso()['bytes'] + $bytes) / 1024 ** 3, fn ($n) => "Tu plan incluye {$n} GB de archivos y ya no queda espacio. Amplía tu plan para subir más.");
    }

    private static function exigir(string $que, float $total, callable $mensaje): void
    {
        if (! Colegio::esNube()) {
            return;
        }
        $limite = self::limite($que);
        if ($limite !== null && $total > $limite) {
            throw new ErrorAcceso($mensaje($limite == (int) $limite ? (int) $limite : $limite), 422, ['limite_plan' => $que]);
        }
    }
}
