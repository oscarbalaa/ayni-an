-- Conducta y llamadas a Dirección de la IEP El Señor es mi Pastor. DATOS SINTÉTICOS.
-- La carga original solo registra incidencias que nacen de una falta o una tardanza. Aquí se agregan las de
-- convivencia y las llamadas a Dirección, para que la IA pueda usarlas.
-- Supuestos del generador (no son hallazgos sobre estudiantes reales):
--   * la conducta empeora cerca de los episodios de bajo rendimiento, a veces unas dos semanas antes;
--   * un 8 % de estudiantes tiene conducta inquieta sin problemas académicos, para que la señal no sea perfecta.
-- La transacción la abre ayni:cargar-colegio.
SET LOCAL TIME ZONE 'America/Lima';

CREATE TEMPORARY TABLE co_semanas ON COMMIT DROP AS
SELECT x.*,
    CASE
        WHEN x.t = 1 AND x.bimestre = x.objetivo AND x.semana <= 5 THEN 22
        WHEN x.t = 2 AND x.bimestre = x.objetivo AND x.semana >= 4 THEN 26
        WHEN x.t = 3 AND x.persistente THEN 22
        WHEN x.t = 4 AND (x.bimestre IN (1, 3) OR (x.bimestre = 4 AND x.semana >= 5)) THEN 22
        WHEN x.inquieto THEN 18
        WHEN x.t = 7 THEN 6
        ELSE 2
    END AS probabilidad
FROM (
    SELECT m.id AS matricula_id, b.id AS subperiodo_id, b.numero AS bimestre, n.s AS semana,
        a.tutor_docente_id, d.usuario_id AS tutor_usuario, k.t,
        CASE WHEN e.id BETWEEN 10701 AND 10706 THEN 4 ELSE 1 + crc32(convert_to(CONCAT('cambio:', m.id), 'UTF8')) % 4 END AS objetivo,
        (e.id = 10703 AND m.periodo_id = 2026)
            OR (e.id <> 10703 AND m.periodo_id = 2024 + crc32(convert_to(CONCAT('episodio:', e.id), 'UTF8')) % 3) AS persistente,
        crc32(convert_to(CONCAT('inquieto:', e.id), 'UTF8')) % 100 < 8 AS inquieto,
        b.fecha_inicio + (n.s - 1) * 7 + (crc32(convert_to(CONCAT('dia:', m.id, ':', b.id, ':', n.s), 'UTF8')) % 5)::int AS fecha
    FROM matricula m
    JOIN estudiante e ON e.id = m.estudiante_id
    JOIN aula a ON a.id = m.aula_id
    JOIN docente d ON d.id = a.tutor_docente_id
    JOIN subperiodo b ON b.periodo_id = m.periodo_id
    CROSS JOIN generate_series(1, 10) AS n(s)
    CROSS JOIN LATERAL (
        SELECT CASE
            WHEN e.id BETWEEN 10701 AND 10706 THEN (e.id - 10700)::int
            WHEN h.v < 5 THEN 1 WHEN h.v < 10 THEN 2 WHEN h.v < 14 THEN 3 WHEN h.v < 18 THEN 4
            WHEN h.v < 49 THEN 5 WHEN h.v < 67 THEN 6 ELSE 7 END AS t
        FROM (SELECT crc32(convert_to(CONCAT(split_part(e.codigo, '-', 2), '/', split_part(e.codigo, '-', 3)::int / 100, '/',
            split_part(e.codigo, '-', 3)::int % 100), 'UTF8')) % 100 AS v) AS h
    ) AS k
) AS x
WHERE EXISTS (SELECT 1 FROM sesion_clase s JOIN curso_aula c ON c.id = s.curso_aula_id
    JOIN matricula m ON m.aula_id = c.aula_id WHERE m.id = x.matricula_id AND s.fecha = x.fecha);

INSERT INTO incidencia (matricula_id, tipo_incidencia_id, registrado_por, fecha, gravedad, descripcion, created_at, updated_at)
SELECT s.matricula_id, t.id, s.tutor_usuario, s.fecha, g.gravedad,
    CASE g.gravedad
        WHEN 'GRAVE' THEN 'Conflicto con un compañero durante el recreo. Se separó a los estudiantes y se informó a Dirección.'
        WHEN 'MODERADA' THEN 'Interrumpió la clase de forma reiterada y no atendió las indicaciones del docente.'
        ELSE 'Conversación constante durante la clase. Se le recordó el acuerdo de convivencia del aula.' END,
    s.fecha + time '13:10', s.fecha + time '13:10'
FROM co_semanas s
JOIN tipo_incidencia t ON t.nombre = 'Convivencia'
CROSS JOIN LATERAL (SELECT CASE WHEN r.v < 14 THEN 'GRAVE' WHEN r.v < 48 THEN 'MODERADA' ELSE 'LEVE' END AS gravedad
    FROM (SELECT crc32(convert_to(CONCAT('grav:', s.matricula_id, ':', s.fecha), 'UTF8')) % 100 AS v) AS r) AS g
WHERE crc32(convert_to(CONCAT('conv:', s.matricula_id, ':', s.fecha), 'UTF8')) % 100 < s.probabilidad;

INSERT INTO llamada_direccion (matricula_id, incidencia_id, registrado_por, fecha, motivo, cita_apoderado, acuerdo, created_at, updated_at)
SELECT i.matricula_id, i.id, (SELECT MIN(usuario_id) FROM personal_administrativo), i.fecha,
    CASE t.nombre WHEN 'Convivencia' THEN 'Conducta en el aula o el recreo'
        WHEN 'Puntualidad' THEN 'Tardanzas reiteradas' ELSE 'Inasistencias y actividades pendientes' END,
    i.gravedad = 'GRAVE' OR crc32(convert_to(CONCAT('cita:', i.id), 'UTF8')) % 100 < 20,
    CASE WHEN i.gravedad = 'GRAVE' THEN 'Reunión con el apoderado y seguimiento semanal del tutor.'
        ELSE 'El estudiante se comprometió a mejorar; el tutor lo revisará en dos semanas.' END,
    i.fecha + time '14:00', i.fecha + time '14:00'
FROM incidencia i JOIN tipo_incidencia t ON t.id = i.tipo_incidencia_id
WHERE crc32(convert_to(CONCAT('dir:', i.id), 'UTF8')) % 100 < CASE i.gravedad WHEN 'GRAVE' THEN 90 WHEN 'MODERADA' THEN 40 ELSE 5 END;
