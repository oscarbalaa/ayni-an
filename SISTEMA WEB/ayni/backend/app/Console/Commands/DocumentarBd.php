<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/** Genera el diccionario de datos y el diagrama ER (Mermaid) leyendo la BD real. */
class DocumentarBd extends Command
{
    protected $signature = 'ayni:documentar-bd {--salida=docs : Carpeta donde se escriben los archivos}';

    protected $description = 'Genera diccionario.md y diagrama-er.md a partir de la base de datos';

    private const OMITIR = ['migrations', 'personal_access_tokens'];

    private const GRUPOS = [
        'Seguridad' => ['rol', 'usuario', 'auditoria', 'recuperacion_password', 'captcha_desafio', 'uso_prediccion'],
        'Personas' => ['persona', 'personal_administrativo', 'docente', 'estudiante', 'apoderado'],
        'Configuración' => ['institucion', 'escala_literal'],
        'Estructura académica' => ['periodo_academico', 'subperiodo', 'grado', 'seccion', 'aula', 'coordinacion', 'matricula', 'asignatura', 'curso_aula', 'horario'],
        'Seguimiento académico' => ['tipo_evaluacion', 'archivo', 'evaluacion', 'evaluacion_material', 'entrega', 'nota_evaluacion', 'calificacion_periodo', 'sesion_clase', 'asistencia', 'tipo_incidencia', 'incidencia', 'llamada_direccion'],
        'Riesgo, alertas y notificaciones' => ['modelo_ml', 'prediccion_riesgo', 'factor_riesgo', 'recomendacion', 'alerta_estudiantil', 'intervencion', 'historial_alerta', 'alerta_administrativa', 'notificacion'],
    ];

    public function handle(): int
    {
        $salida = rtrim($this->option('salida'), '/\\');
        if (! is_dir($salida)) {
            mkdir($salida, 0775, true);
        }

        $tablas = $this->tablas();
        file_put_contents("{$salida}/diccionario.md", $this->diccionario($tablas));
        file_put_contents("{$salida}/diagrama-er.md", $this->diagrama($tablas));

        $this->info(count($tablas).' tablas documentadas en '.$salida);

        return self::SUCCESS;
    }

    private function tablas(): Collection
    {
        $columnas = collect(DB::select(<<<'SQL'
            SELECT c.relname AS tabla, a.attname AS campo, format_type(a.atttypid, a.atttypmod) AS tipo,
                   CASE WHEN a.attnotnull THEN 'NO' ELSE 'YES' END AS nulo,
                   CASE WHEN EXISTS (SELECT 1 FROM pg_index i WHERE i.indrelid = c.oid AND i.indisprimary AND a.attnum = ANY (i.indkey)) THEN 'PRI'
                        WHEN EXISTS (SELECT 1 FROM pg_index i WHERE i.indrelid = c.oid AND i.indisunique AND i.indnkeyatts = 1 AND i.indkey[0] = a.attnum) THEN 'UNI'
                        ELSE '' END AS clave,
                   CASE WHEN a.attidentity <> '' OR a.attgenerated <> '' THEN NULL ELSE pg_get_expr(d.adbin, d.adrelid) END AS defecto,
                   a.attgenerated <> '' AS calculada, col_description(c.oid, a.attnum) AS comentario
            FROM pg_class c
            JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
            LEFT JOIN pg_attrdef d ON d.adrelid = c.oid AND d.adnum = a.attnum
            WHERE c.relkind = 'r' AND c.relnamespace = current_schema()::regnamespace
            ORDER BY c.relname, a.attnum
            SQL))->groupBy('tabla');
        $fks = collect(DB::select(<<<'SQL'
            SELECT c.conrelid::regclass::text AS tabla, a.attname AS campo, r.relname AS ref_tabla, ra.attname AS ref_campo
            FROM pg_constraint c
            CROSS JOIN LATERAL unnest(c.conkey, c.confkey) AS k(col, ref)
            JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = k.col
            JOIN pg_class r ON r.oid = c.confrelid
            JOIN pg_attribute ra ON ra.attrelid = c.confrelid AND ra.attnum = k.ref
            WHERE c.contype = 'f' AND c.connamespace = current_schema()::regnamespace
            SQL))->groupBy('tabla');
        $checks = collect(DB::select(<<<'SQL'
            SELECT conrelid::regclass::text AS tabla, conname AS nombre, pg_get_constraintdef(oid, true) AS condicion
            FROM pg_constraint WHERE contype = 'c' AND connamespace = current_schema()::regnamespace
            SQL))->groupBy('tabla');
        $comentarios = collect(DB::select("SELECT relname AS tabla, obj_description(oid, 'pg_class') AS comentario FROM pg_class WHERE relkind = 'r' AND relnamespace = current_schema()::regnamespace"))->pluck('comentario', 'tabla');

        $orden = array_merge(...array_values(self::GRUPOS));

        return $columnas->keys()
            ->reject(fn ($t) => in_array($t, self::OMITIR, true))
            ->sortBy(fn ($t) => array_search($t, $orden, true) === false ? 999 : array_search($t, $orden, true))
            ->mapWithKeys(fn ($t) => [$t => (object) [
                'nombre' => $t,
                'comentario' => $comentarios[$t] ?? '',
                'columnas' => $columnas[$t],
                'fks' => ($fks[$t] ?? collect())->keyBy('campo'),
                'checks' => $checks[$t] ?? collect(),
            ]]);
    }

    private function diccionario(Collection $tablas): string
    {
        $md = "# Diccionario de datos de AYNI\n\n";
        $md .= "Generado desde la base de datos con `php artisan ayni:documentar-bd`. **No editar a mano.**\n\n";
        $md .= "{$tablas->count()} tablas · PostgreSQL 18 · `UTF8` · un esquema por colegio\n\n";

        foreach (self::GRUPOS as $grupo => $nombres) {
            $md .= "## {$grupo}\n\n";
            foreach ($nombres as $nombre) {
                if (! isset($tablas[$nombre])) {
                    continue;
                }
                $t = $tablas[$nombre];
                $md .= "### `{$t->nombre}`\n\n{$t->comentario}\n\n";
                $md .= "| Campo | Tipo | Nulo | Clave | Por defecto | Descripción |\n|---|---|---|---|---|---|\n";
                foreach ($t->columnas as $c) {
                    $clave = match ($c->clave) {
                        'PRI' => 'PK',
                        'UNI' => 'Única',
                        default => '',
                    };
                    if (isset($t->fks[$c->campo])) {
                        $fk = $t->fks[$c->campo];
                        $clave = trim($clave.' FK → '.$fk->ref_tabla);
                    }
                    $descripcion = (string) $c->comentario;
                    if ($c->calculada && ! str_starts_with($descripcion, 'Calculada')) {
                        $descripcion = trim($descripcion.' (columna calculada)');
                    }
                    $defecto = $c->defecto === null ? '' : '`'.str_replace('|', '\|', $c->defecto).'`';
                    $md .= "| `{$c->campo}` | {$c->tipo} | ".($c->nulo === 'YES' ? 'Sí' : 'No')." | {$clave} | {$defecto} | ".str_replace('|', '\|', $descripcion)." |\n";
                }
                if ($t->checks->isNotEmpty()) {
                    $md .= "\n**Restricciones:**\n\n";
                    foreach ($t->checks->sortBy('nombre') as $ck) {
                        $md .= "- `{$ck->nombre}`: `".$this->condicion($ck->condicion)."`\n";
                    }
                }
                $md .= "\n";
            }
        }

        return $md;
    }

    /** Sin las conversiones de tipo y con "IN (…)" en vez de "= ANY (ARRAY[…])" */
    private function condicion(string $sql): string
    {
        $sql = preg_replace('/::(character varying|\w+)(\(\d+\))?(\[\])?/', '', $sql);

        return preg_replace(['/\s+/', '/= ANY \(ARRAY\[(.*?)\]\)/', '/^CHECK \((.*)\)$/'], [' ', 'IN ($1)', '$1'], $sql);
    }

    private function diagrama(Collection $tablas): string
    {
        $md = "# Diagrama entidad-relación de AYNI\n\n";
        $md .= "Generado desde la base de datos con `php artisan ayni:documentar-bd`. GitHub y VS Code muestran el diagrama directamente.\n\n";

        foreach (self::GRUPOS as $grupo => $nombres) {
            $incluidas = array_values(array_filter($nombres, fn ($n) => isset($tablas[$n])));
            $md .= "## {$grupo}\n\n```mermaid\nerDiagram\n";
            $relacionadas = [];
            foreach ($incluidas as $nombre) {
                foreach ($tablas[$nombre]->fks as $fk) {
                    $relacionadas[$fk->ref_tabla] = true;
                    $md .= "    {$fk->ref_tabla} ||--o{ {$nombre} : \"{$fk->campo}\"\n";
                }
            }
            foreach (array_unique(array_merge($incluidas, array_keys($relacionadas))) as $nombre) {
                $t = $tablas[$nombre];
                $md .= "    {$nombre} {\n";
                $propia = in_array($nombre, $incluidas, true);
                foreach ($t->columnas as $c) {
                    $esPk = $c->clave === 'PRI';
                    $esFk = isset($t->fks[$c->campo]);
                    if (! $propia && ! $esPk) {
                        continue;
                    }
                    $tipo = strtolower(preg_split('/[\s(]/', $c->tipo)[0]);
                    $marca = $esPk ? ' PK' : ($esFk ? ' FK' : ($c->clave === 'UNI' ? ' UK' : ''));
                    $md .= "        {$tipo} {$c->campo}{$marca}\n";
                }
                $md .= "    }\n";
            }
            $md .= "```\n\n";
        }

        return $md;
    }
}
