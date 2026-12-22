<?php

namespace App\Servicios\Riesgo;

use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/**
 * Señales que recibe la IA, calculadas solo con lo ocurrido hasta la fecha de corte.
 * La misma consulta arma los datos de entrenamiento (ayni:exportar-dataset) y las predicciones del día,
 * para que el modelo vea siempre lo mismo.
 */
class Indicadores
{
    public const VARIABLES = [
        'semana', 'asistencia', 'asistencia_reciente', 'tardanzas', 'promedio', 'promedio_minimo', 'tendencia', 'no_entregadas',
        'incidencias', 'gravedad_conducta', 'llamadas_direccion', 'citas_apoderado', 'promedio_previo', 'asistencia_previa',
    ];

    private const SQL = <<<'SQL'
        WITH alumnos AS (
            SELECT m.id, m.aula_id, m.estudiante_id FROM matricula m
            WHERE m.periodo_id = :periodo AND m.estado = 'ACTIVA' AND (CAST(:ids AS bigint[]) IS NULL OR m.id = ANY(CAST(:ids2 AS bigint[])))
        ), b AS (
            SELECT id, numero, periodo_id, fecha_inicio, CAST(:corte AS date) AS corte FROM subperiodo WHERE id = :bimestre
        ), previo AS (
            SELECT s.id FROM subperiodo s, b WHERE s.fecha_fin < b.fecha_inicio ORDER BY s.fecha_fin DESC LIMIT 1
        ), asis AS (
            SELECT a.matricula_id,
                100.0 * COUNT(*) FILTER (WHERE a.estado <> 'F') / COUNT(*) AS asistencia,
                100.0 * COUNT(*) FILTER (WHERE a.estado <> 'F' AND s.fecha > b.corte - 14) / NULLIF(COUNT(*) FILTER (WHERE s.fecha > b.corte - 14), 0) AS asistencia_reciente,
                100.0 * COUNT(*) FILTER (WHERE a.estado = 'T') / COUNT(*) AS tardanzas
            FROM asistencia a JOIN sesion_clase s ON s.id = a.sesion_clase_id JOIN b ON s.subperiodo_id = b.id
            WHERE s.estado = 'DEFINITIVO' AND s.fecha <= b.corte AND a.matricula_id IN (SELECT id FROM alumnos) GROUP BY a.matricula_id
        ), cursos AS (
            SELECT n.matricula_id, e.curso_aula_id,
                SUM(n.nota * 20 / e.puntaje_maximo * e.peso) / SUM(e.peso) AS promedio
            FROM nota_evaluacion n JOIN evaluacion e ON e.id = n.evaluacion_id JOIN b ON e.subperiodo_id = b.id
            WHERE e.estado = 'PUBLICADA' AND n.nota IS NOT NULL AND n.created_at < b.corte + 1
            GROUP BY n.matricula_id, e.curso_aula_id
        ), notas AS (
            SELECT matricula_id, AVG(promedio) AS promedio, MIN(promedio) AS promedio_minimo FROM cursos GROUP BY matricula_id
        ), tendencia AS (
            SELECT n.matricula_id,
                AVG(n.nota * 20 / e.puntaje_maximo) FILTER (WHERE e.fecha_limite > b.corte - 14)
                - AVG(n.nota * 20 / e.puntaje_maximo) FILTER (WHERE e.fecha_limite <= b.corte - 14) AS tendencia
            FROM nota_evaluacion n JOIN evaluacion e ON e.id = n.evaluacion_id JOIN b ON e.subperiodo_id = b.id
            WHERE e.estado = 'PUBLICADA' AND n.nota IS NOT NULL AND n.created_at < b.corte + 1 GROUP BY n.matricula_id
        ), tareas AS (
            SELECT al.id AS matricula_id,
                100.0 * COUNT(*) FILTER (WHERE en.id IS NULL AND COALESCE(n.estado_entrega, 'PENDIENTE') NOT IN ('ENTREGADO', 'TARDIO')) / COUNT(*) AS no_entregadas
            FROM alumnos al JOIN curso_aula c ON c.aula_id = al.aula_id
            JOIN evaluacion e ON e.curso_aula_id = c.id JOIN b ON e.subperiodo_id = b.id
            LEFT JOIN entrega en ON en.evaluacion_id = e.id AND en.matricula_id = al.id AND en.estado = 'ENTREGADA' AND en.entregada_en < b.corte + 1
            LEFT JOIN nota_evaluacion n ON n.evaluacion_id = e.id AND n.matricula_id = al.id AND n.created_at < b.corte + 1
            WHERE e.requiere_entrega AND e.estado = 'PUBLICADA' AND e.fecha_limite < b.corte GROUP BY al.id
        ), conducta AS (
            SELECT i.matricula_id, COUNT(*) AS incidencias,
                SUM(CASE i.gravedad WHEN 'GRAVE' THEN 3 WHEN 'MODERADA' THEN 2 ELSE 1 END) AS gravedad_conducta
            FROM incidencia i JOIN b ON i.fecha BETWEEN b.corte - 45 AND b.corte GROUP BY i.matricula_id
        ), direccion AS (
            SELECT l.matricula_id, COUNT(*) AS llamadas, COUNT(*) FILTER (WHERE l.cita_apoderado) AS citas
            FROM llamada_direccion l JOIN b ON l.fecha BETWEEN b.corte - 60 AND b.corte GROUP BY l.matricula_id
        ), notas_previas AS (
            SELECT m.estudiante_id, AVG(cp.promedio) AS promedio
            FROM calificacion_periodo cp JOIN previo ON previo.id = cp.subperiodo_id JOIN matricula m ON m.id = cp.matricula_id GROUP BY m.estudiante_id
        ), asis_previa AS (
            SELECT m.estudiante_id, 100.0 * COUNT(*) FILTER (WHERE a.estado <> 'F') / COUNT(*) AS asistencia
            FROM asistencia a JOIN sesion_clase s ON s.id = a.sesion_clase_id JOIN previo ON previo.id = s.subperiodo_id JOIN matricula m ON m.id = a.matricula_id
            WHERE m.estudiante_id IN (SELECT estudiante_id FROM alumnos) GROUP BY m.estudiante_id
        )
        SELECT al.id AS matricula_id, al.estudiante_id,
            (b.corte - b.fecha_inicio) / 7 + 1 AS semana,
            ROUND(asis.asistencia, 1) AS asistencia, ROUND(asis.asistencia_reciente, 1) AS asistencia_reciente, ROUND(asis.tardanzas, 1) AS tardanzas,
            ROUND(notas.promedio, 2) AS promedio, ROUND(notas.promedio_minimo, 2) AS promedio_minimo, ROUND(tendencia.tendencia, 2) AS tendencia,
            ROUND(tareas.no_entregadas, 1) AS no_entregadas,
            COALESCE(conducta.incidencias, 0) AS incidencias, COALESCE(conducta.gravedad_conducta, 0) AS gravedad_conducta,
            COALESCE(direccion.llamadas, 0) AS llamadas_direccion, COALESCE(direccion.citas, 0) AS citas_apoderado,
            ROUND(np.promedio, 2) AS promedio_previo, ROUND(ap.asistencia, 1) AS asistencia_previa
        FROM alumnos al CROSS JOIN b
        LEFT JOIN asis ON asis.matricula_id = al.id LEFT JOIN notas ON notas.matricula_id = al.id
        LEFT JOIN tendencia ON tendencia.matricula_id = al.id LEFT JOIN tareas ON tareas.matricula_id = al.id
        LEFT JOIN conducta ON conducta.matricula_id = al.id LEFT JOIN direccion ON direccion.matricula_id = al.id
        LEFT JOIN notas_previas np ON np.estudiante_id = al.estudiante_id LEFT JOIN asis_previa ap ON ap.estudiante_id = al.estudiante_id
        ORDER BY al.id
        SQL;

    /** @return Collection<int, array<string, float|null>> señales por matrícula; sin clases ni notas no hay qué evaluar */
    public function al(object $bimestre, string $corte, ?array $matriculas = null): Collection
    {
        $ids = $matriculas === null ? null : '{'.implode(',', array_map('intval', $matriculas)).'}';
        $filas = DB::select(self::SQL, ['periodo' => $bimestre->periodo_id, 'bimestre' => $bimestre->id, 'corte' => $corte, 'ids' => $ids, 'ids2' => $ids]);

        return collect($filas)
            ->filter(fn ($f) => $f->asistencia !== null || $f->promedio !== null)
            ->mapWithKeys(fn ($f) => [$f->matricula_id => collect(self::VARIABLES)->mapWithKeys(fn ($v) => [$v => $f->$v === null ? null : (float) $f->$v])->all()]);
    }
}
