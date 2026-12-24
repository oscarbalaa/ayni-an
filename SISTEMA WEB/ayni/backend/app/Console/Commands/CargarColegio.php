<?php

namespace App\Console\Commands;

use App\Servicios\Nube\Colegio;
use App\Servicios\Nube\Servicio;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

/** Carga los datos sintéticos de la IEP El Señor es mi Pastor en un esquema recién migrado y vacío */
class CargarColegio extends Command
{
    protected $signature = 'ayni:cargar-colegio {--colegio= : Código del colegio en la versión Cloud; crea su esquema} {--nombre=Colegio Demo AYNI : Nombre del colegio en la versión Cloud} {--plan=academico : Plan con el que empieza en la versión Cloud} {--correo= : Correo de contacto del colegio en la versión Cloud} {--clave= : Contraseña inicial de todas las cuentas; si falta, se genera una}';

    protected $description = 'Carga el colegio piloto: 3 años, 24 aulas, conducta y llamadas a Dirección';

    public function handle(): int
    {
        if ($codigo = $this->option('colegio')) {
            DB::statement('CREATE SCHEMA IF NOT EXISTS '.Colegio::esquema($codigo));
            Colegio::usar($codigo);
        }
        $this->call('migrate', ['--force' => true]);
        $nuevo = ! DB::table('rol')->exists();
        if ($nuevo) {
            $clave = $this->option('clave') ?: 'Ayni#'.random_int(100000, 999999);
            // Todo o nada: una carga cortada no deja el nombre ni las claves del archivo, y se puede repetir
            DB::transaction(function () use ($codigo, $clave) {
                foreach (['carga_iesmp', 'conducta_iesmp'] as $archivo) {
                    DB::unprepared(file_get_contents(database_path("datos/{$archivo}.sql")));
                }
                if ($codigo) {
                    DB::table('institucion')->update(['nombre' => $this->option('nombre'), 'ugel' => null, 'direccion' => null]);
                }
                DB::table('usuario')->update(['password_hash' => Hash::make($clave)]);
            });
            DB::statement('ANALYZE');
            $this->info(DB::table('estudiante')->count().' estudiantes cargados. Contraseña inicial de las cuentas: '.$clave);
        } else {
            $this->info('El esquema ya tiene datos: no se volvió a cargar.');
        }
        // Se puede repetir: el servicio ignora un colegio que ya está de alta
        if ($codigo && Servicio::activo('suscripciones')) {
            Servicio::http('suscripciones')->post('/v1/colegios', [
                'codigo' => $codigo,
                'nombre' => DB::table('institucion')->value('nombre'),
                'correo' => $this->option('correo') ?: 'direccion@colegio.example',
                'plan' => $this->option('plan'),
            ])->throw();
            $this->info("Colegio {$codigo} de alta con el plan {$this->option('plan')}.");
        }

        return self::SUCCESS;
    }
}
