<?php

namespace App\Servicios\Riesgo;

use App\Servicios\Nube\Servicio;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Pide las predicciones al servicio de IA y las traduce a lo que el tutor lee.
 * Solo viajan números y el id interno de la matrícula: ni nombres, ni documentos, ni textos de incidencias.
 */
class MotorIa
{
    /** Desde cuántos puntos de probabilidad una señal se considera causa y recibe recomendación */
    public const RELEVANTE = 0.03;

    public static function activo(): bool
    {
        return Servicio::activo('ia');
    }

    /**
     * @param  Collection<int, array<string, float|null>>  $senales  por matrícula
     * @return array{modelo: int, resultados: array<int, array>}|null null si el servicio no respondió
     */
    public function evaluar(Collection $senales): ?array
    {
        try {
            $resultados = [];
            $modelo = null;
            foreach ($senales->chunk(1000) as $bloque) {
                $r = Servicio::http('ia', 20)->post('/v1/predicciones', [
                    'estudiantes' => $bloque->map(fn ($s, $id) => ['ref' => (string) $id] + array_filter($s, fn ($v) => $v !== null))->values()->all(),
                ])->throw()->json();
                $modelo ??= $this->modelo($r['modelo'], $r['version']);
                foreach ($r['predicciones'] as $p) {
                    $resultados[(int) $p['ref']] = $this->traducir($p, $senales[(int) $p['ref']]);
                }
            }

            return ['modelo' => $modelo, 'resultados' => $resultados];
        } catch (Throwable $e) {
            Log::warning('La IA no respondió: se usan las reglas', ['error' => class_basename($e)]);

            return null;
        }
    }

    /** El modelo que respondió queda registrado y activo: cada predicción sabe con cuál se hizo */
    private function modelo(string $nombre, string $version): int
    {
        $fila = DB::table('modelo_ml')->where('nombre', $nombre)->where('version', $version)->first(['id', 'activo']);
        if ($fila?->activo) {
            return $fila->id;
        }
        $ficha = Servicio::http('ia')->get('/v1/modelo')->throw()->json();

        return DB::transaction(function () use ($nombre, $version, $ficha) {
            DB::table('modelo_ml')->update(['activo' => false]);
            DB::table('modelo_ml')->updateOrInsert(['nombre' => $nombre, 'version' => $version], [
                'algoritmo' => mb_substr($ficha['algoritmo'], 0, 60),
                'metricas' => json_encode($ficha['metricas_prueba']),
                'activo' => true,
            ]);

            return DB::table('modelo_ml')->where('nombre', $nombre)->where('version', $version)->value('id');
        });
    }

    /** Reparte entre las señales los puntos que separan al estudiante del caso promedio: se suman y dan la diferencia */
    private function traducir(array $p, array $s): array
    {
        $prob = (float) $p['probabilidad'];
        $aporte = array_sum(array_column($p['factores'], 'contribucion'));
        $z = log(max($prob, 1e-6) / max(1 - $prob, 1e-6));
        $promedio = 1 / (1 + exp($aporte - $z));
        $puntos = abs($aporte) > 1e-6 ? ($prob - $promedio) / $aporte : 0;

        $factores = [];
        foreach ($p['factores'] as $f) {
            [$valor, $texto] = $this->describir($f['variable'], $s);
            $factores[] = ['variable' => $f['variable'], 'valor' => $valor, 'contribucion' => round($f['contribucion'] * $puntos, 4), 'descripcion' => $texto];
        }
        usort($factores, fn ($a, $b) => $b['contribucion'] <=> $a['contribucion']);

        return ['nivel' => $p['nivel'], 'probabilidad' => round($prob, 4), 'factores' => $factores, 'recomendaciones' => $p['nivel'] === 'BAJO' ? [] : $this->recomendaciones($factores, $s)];
    }

    /** @return array{0: string, 1: string} valor corto y frase completa */
    private function describir(string $variable, array $s): array
    {
        $pct = fn (?float $v) => $v === null ? 'sin datos' : MotorReglas::porcentaje($v);
        $nota = fn (?float $v) => $v === null ? 'sin notas' : MotorReglas::nota($v);
        $veces = fn (float $n, string $uno, string $varios) => (int) $n.' '.((int) $n === 1 ? $uno : $varios);

        return match ($variable) {
            'asistencia' => [$pct($s['asistencia']), $s['asistencia'] === null ? 'Aún no hay clases registradas en el bimestre.' : "Asistencia de {$pct($s['asistencia'])} en el bimestre".($s['asistencia_reciente'] === null ? '.' : " y de {$pct($s['asistencia_reciente'])} en las dos últimas semanas.")],
            'tardanzas' => [$pct($s['tardanzas']), $s['tardanzas'] === null ? 'Aún no hay registro de tardanzas.' : "Llegó tarde al {$pct($s['tardanzas'])} de sus clases."],
            'promedio' => [$nota($s['promedio']), $s['promedio'] === null ? 'Aún no tiene notas en el bimestre.' : "Promedio de {$nota($s['promedio'])}; su curso más bajo va en {$nota($s['promedio_minimo'])}."],
            'tendencia' => [$s['tendencia'] === null ? 'sin datos' : ($s['tendencia'] > 0 ? '+' : '').$nota($s['tendencia']), match (true) {
                $s['tendencia'] === null => 'Aún no hay notas suficientes para ver su tendencia.',
                $s['tendencia'] <= -0.5 => "Sus notas bajaron {$nota(abs($s['tendencia']))} puntos en las dos últimas semanas.",
                $s['tendencia'] >= 0.5 => "Sus notas subieron {$nota($s['tendencia'])} puntos en las dos últimas semanas.",
                default => 'Sus notas se mantienen estables.',
            }],
            'no_entregadas' => [$pct($s['no_entregadas']), $s['no_entregadas'] === null ? 'Aún no hay tareas vencidas.' : "No entregó el {$pct($s['no_entregadas'])} de sus tareas vencidas."],
            'conducta' => [(string) (int) $s['incidencias'], $s['incidencias'] > 0 ? "{$veces($s['incidencias'], 'incidencia', 'incidencias')} de conducta en los últimos 45 días." : 'Sin incidencias de conducta en los últimos 45 días.'],
            'direccion' => [(string) (int) $s['llamadas_direccion'], $s['llamadas_direccion'] > 0
                ? "{$veces($s['llamadas_direccion'], 'llamada', 'llamadas')} a Dirección en los últimos 60 días".($s['citas_apoderado'] > 0 ? ", {$veces($s['citas_apoderado'], 'con cita', 'con citas')} a su apoderado." : '.')
                : 'Sin llamadas a Dirección en los últimos 60 días.'],
            default => ['', $variable],
        };
    }

    private function recomendaciones(array $factores, array $s): array
    {
        $lista = [];
        foreach (array_slice(array_filter($factores, fn ($f) => $f['contribucion'] >= self::RELEVANTE), 0, 3) as $i => $f) {
            $texto = match ($f['variable']) {
                'asistencia' => 'Contactar al apoderado para conversar sobre las faltas y acordar apoyos.',
                'tardanzas' => 'Conversar con el estudiante y su familia sobre el horario de llegada.',
                'promedio' => 'Coordinar reforzamiento con los docentes de sus cursos más bajos.',
                'tendencia' => 'Entrevistar al estudiante: sus notas bajaron en las últimas semanas.',
                'no_entregadas' => 'Acordar un plan para ponerse al día con las tareas pendientes.',
                'conducta' => 'Revisar sus incidencias con tutoría y acordar compromisos de convivencia.',
                'direccion' => $s['citas_apoderado'] > 0 ? 'Dar seguimiento a los acuerdos tomados en Dirección con el apoderado.' : 'Citar al apoderado para revisar lo conversado en Dirección.',
                default => null,
            };
            if ($texto) {
                $lista[] = ['descripcion' => $texto, 'prioridad' => $i === 0 ? 1 : 2];
            }
        }

        return $lista ?: [['descripcion' => 'Conversar con el estudiante y revisar su avance la próxima semana.', 'prioridad' => 2]];
    }
}
