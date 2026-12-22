<?php

namespace App\Servicios\Nube;

use Illuminate\Support\Facades\DB;
use RuntimeException;
use ZipArchive;

/** Todos los datos del colegio en un .zip con un CSV por tabla, para que pueda llevárselos cuando quiera */
class Exportacion
{
    private const OMITIR = ['migrations', 'personal_access_tokens', 'recuperacion_password', 'captcha_desafio', 'failed_jobs', 'jobs', 'password_reset_tokens'];

    private const SECRETAS = ['password_hash', 'remember_token'];

    /** @return string ruta temporal del .zip; quien la pide la borra al enviarla */
    public function crear(): string
    {
        set_time_limit(300);
        $columnas = collect(DB::select("SELECT c.table_name, c.column_name FROM information_schema.columns c JOIN information_schema.tables t USING (table_schema, table_name)
            WHERE c.table_schema = current_schema() AND t.table_type = 'BASE TABLE' ORDER BY c.table_name, c.ordinal_position"))
            ->reject(fn ($c) => in_array($c->table_name, self::OMITIR, true) || in_array($c->column_name, self::SECRETAS, true))
            ->groupBy('table_name');

        $destino = tempnam(sys_get_temp_dir(), 'ayni');
        $zip = new ZipArchive;
        if ($zip->open($destino, ZipArchive::OVERWRITE) !== true) {
            throw new RuntimeException('No se pudo crear el archivo de exportación.');
        }
        $temporales = [];
        try {
            foreach ($columnas as $tabla => $cols) {
                $temporales[] = $csv = tempnam(sys_get_temp_dir(), 'ayni');
                $this->csv($tabla, $cols->pluck('column_name')->all(), $csv);
                $zip->addFile($csv, "{$tabla}.csv");
            }
            $zip->addFromString('LEEME.txt', 'Datos de tu colegio en AYNI, exportados el '.now()->format('d/m/Y H:i').".\r\nCada archivo es una tabla en CSV (UTF-8). No incluye contraseñas.\r\n");
            $zip->close();
        } finally {
            array_map('unlink', $temporales);
        }

        return $destino;
    }

    private function csv(string $tabla, array $columnas, string $ruta): void
    {
        $f = fopen($ruta, 'wb');
        fwrite($f, "\xEF\xBB\xBF");
        fputcsv($f, $columnas);
        $lista = implode(', ', array_map(fn ($c) => "\"{$c}\"", $columnas));
        // Por bloques con cursor: la asistencia de un colegio pasa del millón de filas
        DB::transaction(function () use ($tabla, $lista, $f) {
            DB::statement("DECLARE filas CURSOR FOR SELECT {$lista} FROM \"{$tabla}\"");
            while ($bloque = DB::select('FETCH 5000 FROM filas')) {
                foreach ($bloque as $fila) {
                    fputcsv($f, array_map(self::celda(...), array_values((array) $fila)));
                }
            }
            DB::statement('CLOSE filas');
        });
        fclose($f);
    }

    /** Un texto que empieza como fórmula no debe ejecutarse al abrirlo en Excel */
    private static function celda(mixed $v): mixed
    {
        return is_bool($v) ? (int) $v : (is_string($v) && preg_match('/^[=@\t\r]|^[+-](?![\d.])/', $v) ? "'{$v}" : $v);
    }
}
