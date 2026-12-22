<?php

namespace App\Console\Commands;

use App\Servicios\Nube\Colegio;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

/** Aplica las migraciones pendientes en cada colegio. Se ejecuta en cada publicación de la versión Cloud. */
class MigrarColegios extends Command
{
    protected $signature = 'ayni:migrar-colegios';

    protected $description = 'Aplica las migraciones pendientes en el esquema de cada colegio';

    public function handle(): int
    {
        $esquemas = DB::table('pg_namespace')->where('nspname', 'like', 'c\_%')->orderBy('nspname')->pluck('nspname');
        foreach ($esquemas as $esquema) {
            $this->info($esquema);
            // El código solo tiene letras, números y guiones: el esquema se puede invertir
            Colegio::usar(str_replace('_', '-', substr($esquema, 2)));
            if ($this->call('migrate', ['--force' => true]) !== self::SUCCESS) {
                return self::FAILURE;
            }
        }
        $this->info(count($esquemas).' colegios al día.');

        return self::SUCCESS;
    }
}
