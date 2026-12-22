<?php

namespace App\Console\Commands;

use App\Servicios\Riesgo\Indicadores;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

/**
 * Datos para entrenar la IA: las señales de cada estudiante en un corte y lo que pasó DESPUÉS en ese bimestre.
 * Sin nombres, códigos ni documentos; el estudiante va como un hash que solo sirve para separar los grupos.
 */
class ExportarDataset extends Command
{
    protected $signature = 'ayni:exportar-dataset {salida : Archivo CSV} {--semanas=3,5,7}';

    protected $description = 'Exporta los datos anónimos de entrenamiento de la IA';

    private const RESULTADO = <<<'SQL'
        WITH asis AS (
            SELECT a.matricula_id, 100.0 * COUNT(*) FILTER (WHERE a.estado <> 'F') / COUNT(*) AS v
            FROM asistencia a JOIN sesion_clase s ON s.id = a.sesion_clase_id WHERE s.subperiodo_id = :b1 AND s.fecha > :c1 GROUP BY 1
        ), notas AS (
            SELECT n.matricula_id, SUM(COALESCE(n.nota, 0) * 20 / e.puntaje_maximo * e.peso) / SUM(e.peso) AS v
            FROM nota_evaluacion n JOIN evaluacion e ON e.id = n.evaluacion_id WHERE e.subperiodo_id = :b2 AND e.fecha_limite > :c2 GROUP BY 1
        )
        SELECT a.matricula_id, ROUND(a.v, 1) AS asistencia_final, ROUND(n.v, 2) AS promedio_final, (a.v < :alta OR n.v < :nota)::int AS riesgo
        FROM asis a JOIN notas n USING (matricula_id)
        SQL;

    public function handle(Indicadores $indicadores): int
    {
        $umbral = DB::table('institucion')->first(['umbral_asistencia_alto', 'umbral_promedio_alto']);
        $sal = bin2hex(random_bytes(16));
        $archivo = fopen($this->argument('salida'), 'w');
        fputcsv($archivo, ['estudiante', 'anio', 'bimestre', ...Indicadores::VARIABLES, 'asistencia_final', 'promedio_final', 'riesgo']);
        $total = 0;
        foreach (DB::table('subperiodo as b')->join('periodo_academico as p', 'p.id', '=', 'b.periodo_id')->where('b.fecha_inicio', '<=', today()->toDateString())->orderBy('b.fecha_inicio')->get(['b.*', 'p.nombre as anio']) as $b) {
            $duenos = DB::table('matricula')->where('periodo_id', $b->periodo_id)->pluck('estudiante_id', 'id');
            foreach (explode(',', $this->option('semanas')) as $semana) {
                $corte = date('Y-m-d', strtotime("{$b->fecha_inicio} +".((int) $semana * 7 - 3).' days'));
                $despues = collect(DB::select(self::RESULTADO, ['b1' => $b->id, 'c1' => $corte, 'b2' => $b->id, 'c2' => $corte, 'alta' => $umbral->umbral_asistencia_alto, 'nota' => $umbral->umbral_promedio_alto]))->keyBy('matricula_id');
                foreach ($indicadores->al($b, $corte) as $matricula => $x) {
                    if ($r = $despues->get($matricula)) {
                        fputcsv($archivo, [substr(hash('sha256', $sal.$duenos[$matricula]), 0, 12), $b->anio, $b->numero, ...array_values($x), $r->asistencia_final, $r->promedio_final, $r->riesgo]);
                        $total++;
                    }
                }
            }
        }
        fclose($archivo);
        $this->info("{$total} filas exportadas.");

        return self::SUCCESS;
    }
}
