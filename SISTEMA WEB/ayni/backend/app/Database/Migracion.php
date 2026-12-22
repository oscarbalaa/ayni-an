<?php

namespace App\Database;

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;

/**
 * Base de las migraciones de AYNI: agrega lo que el Schema de Laravel 10 no trae
 * (restricciones CHECK) y las fechas de auditoría con valor por defecto en la BD.
 */
abstract class Migracion extends Migration
{
    /** Compara sin distinguir mayúsculas ni tildes, como lo hacía la base MySQL de la Unidad I */
    protected const SIN_TILDES = 'es_ci';

    protected function check(string $tabla, string $nombre, string $condicion): void
    {
        DB::statement("ALTER TABLE \"{$tabla}\" ADD CONSTRAINT \"{$nombre}\" CHECK ({$condicion})");
    }

    protected function fechas(Blueprint $t): void
    {
        $t->timestamp('created_at')->useCurrent()->comment('Fecha de registro');
        $t->timestamp('updated_at')->useCurrent()->comment('Última modificación');
    }

    /** Índice único que solo cuenta las filas que cumplen la condición */
    protected function unicoSi(string $tabla, string $nombre, string $columnas, string $condicion): void
    {
        DB::statement("CREATE UNIQUE INDEX {$nombre} ON {$tabla} ({$columnas}) WHERE {$condicion}");
    }

    protected function marcarModificacion(string $tabla): void
    {
        DB::statement("CREATE TRIGGER tg_{$tabla}_updated_at BEFORE UPDATE ON {$tabla} FOR EACH ROW EXECUTE FUNCTION fn_marcar_updated_at()");
    }

    /** Lista para un CHECK ... IN (...) */
    protected function valores(array $valores): string
    {
        return implode(', ', array_map(fn ($v) => "'{$v}'", $valores));
    }
}
