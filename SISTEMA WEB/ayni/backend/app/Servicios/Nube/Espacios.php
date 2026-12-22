<?php

namespace App\Servicios\Nube;

use App\Exceptions\ErrorAcceso;
use Database\Seeders\CatalogosSeeder;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

/** Crea y elimina el espacio (esquema y archivos) de un colegio. Lo pide el servicio de suscripciones */
class Espacios
{
    /** @param array{codigo: string, nombre: string, administrador: string, correo: string, contrasena: string} $d */
    public function crear(array $d): void
    {
        $esquema = Colegio::esquema($d['codigo']);
        Colegio::usar($d['codigo']);
        if (DB::selectOne('SELECT 1 FROM pg_namespace WHERE nspname = ?', [$esquema])) {
            $this->repetido($d);

            return;
        }
        // En PostgreSQL crear tablas también se deshace: o queda el espacio completo, o no queda nada
        DB::transaction(function () use ($d, $esquema) {
            DB::statement("CREATE SCHEMA {$esquema}");
            Artisan::call('migrate', ['--force' => true]);
            (new CatalogosSeeder)->run();
            DB::table('institucion')->update(['nombre' => $d['nombre'], 'correo' => $d['correo'], 'direccion' => null, 'ugel' => null]);
            $this->periodo();
            $this->administrador($d);
        });
    }

    public function eliminar(string $codigo): void
    {
        abort_unless(Colegio::valido($codigo), 422);
        if (Servicio::activo('archivos')) {
            Servicio::http('archivos', 60)->delete('/v1/colegios/'.Colegio::esquema($codigo))->throw();
        }
        DB::statement('DROP SCHEMA IF EXISTS '.Colegio::esquema($codigo).' CASCADE');
    }

    /** Suscripciones reintenta si no alcanzó a oír la respuesta: solo se acepta si es el mismo colegio, aún sin uso */
    private function repetido(array $d): void
    {
        $mismo = DB::table('usuario')->where('email', $d['correo'])->whereNull('ultimo_acceso')->update(['password_hash' => Hash::make($d['contrasena'])]);
        if (! $mismo) {
            throw new ErrorAcceso('Ya existe un espacio con ese código.', 409);
        }
    }

    private function administrador(array $d): void
    {
        $partes = preg_split('/\s+/', trim($d['administrador']), 2);
        $persona = DB::table('persona')->insertGetId(['numero_documento' => '00000000', 'nombres' => $partes[0], 'apellidos' => $partes[1] ?? '', 'correo' => $d['correo']]);
        $usuario = DB::table('usuario')->insertGetId([
            'rol_id' => DB::table('rol')->where('codigo', 'ADMIN')->value('id'),
            'username' => $d['correo'], 'email' => $d['correo'], 'password_hash' => Hash::make($d['contrasena']),
        ]);
        DB::table('personal_administrativo')->insert(['persona_id' => $persona, 'usuario_id' => $usuario, 'cargo' => 'Administrador']);
    }

    /** Año escolar listo para empezar; el administrador ajusta las fechas en Estructura académica */
    private function periodo(): void
    {
        $anio = now()->month === 12 ? now()->year + 1 : now()->year;
        $id = DB::table('periodo_academico')->insertGetId(['nombre' => (string) $anio, 'fecha_inicio' => "{$anio}-03-08", 'fecha_fin' => "{$anio}-12-17", 'estado' => 'EN_CURSO']);
        foreach ([['I', '03-08', '05-07'], ['II', '05-17', '07-23'], ['III', '08-09', '10-08'], ['IV', '10-18', '12-17']] as $i => [$n, $inicio, $fin]) {
            DB::table('subperiodo')->insert([
                'periodo_id' => $id, 'numero' => $i + 1, 'nombre' => "{$n} Bimestre",
                'fecha_inicio' => "{$anio}-{$inicio}", 'fecha_fin' => "{$anio}-{$fin}", 'fecha_cierre_notas' => date('Y-m-d', strtotime("{$anio}-{$fin} +7 days")),
            ]);
        }
    }
}
