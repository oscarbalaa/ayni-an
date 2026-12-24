<?php

use App\Servicios\Nube\Colegio;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Tests\Soporte\Fabrica;

// RF-75, RF-79, RF-80: varios colegios en la misma instalación, cada uno en su esquema y con su plan.
// Sin RefreshDatabase: cambiar de esquema abre otra conexión, así que se crean y borran esquemas de verdad.

const CLAVE = ['X-Ayni-Clave' => 'clave-de-prueba'];

beforeEach(function () {
    config(['ayni.modo' => 'cloud', 'ayni.clave_interna' => 'clave-de-prueba', 'ayni.servicios.suscripciones' => 'http://sus.prueba']);
    $this->estados = [];
    Http::fake(function ($r) {
        $codigo = basename(parse_url($r->url(), PHP_URL_PATH));
        $e = test()->estados[$codigo] ?? null;

        return $e ? Http::response($e) : Http::response(['mensaje' => 'No'], 404);
    });
    // Un sufijo por grupo: las pruebas en paralelo comparten la base
    $this->s = str_replace('_', '', (string) env('DB_SCHEMA', 'public'));
    [$this->a, $this->b] = ["prueba-a-{$this->s}", "prueba-b-{$this->s}"];
    foreach ([$this->a, $this->b] as $c) {
        DB::statement('DROP SCHEMA IF EXISTS '.Colegio::esquema($c).' CASCADE');
        $this->estados[$c] = estadoPlan($c);
    }
});

afterEach(function () {
    foreach ([$this->a, $this->b] as $c) {
        DB::statement('DROP SCHEMA IF EXISTS '.Colegio::esquema($c).' CASCADE');
    }
    Colegio::olvidar();
    config(['database.connections.pgsql.search_path' => env('DB_SCHEMA', 'public')]);
    DB::purge('pgsql');
});

function estadoPlan(string $codigo, string $estado = 'ACTIVO', array $plan = []): array
{
    return ['codigo' => $codigo, 'nombre' => $codigo, 'correo' => 'admin@a.edu.pe', 'estado' => $estado, 'vence_en' => null, 'ultimo_dia_en' => null, 'eliminacion_en' => null, 'eliminado_en' => null,
        'plan' => $plan + ['plan' => 'gratis', 'estudiantes' => 40, 'aulas' => 1, 'gb' => 0.5, 'predicciones' => 160]];
}

function crearColegio(string $codigo, string $nombre = 'Colegio de Prueba')
{
    return test()->postJson('/api/v1/interno/colegios', ['codigo' => $codigo, 'nombre' => $nombre, 'administrador' => 'Ana Torres', 'correo' => 'admin@a.edu.pe', 'contrasena' => 'Clave#Segura2026'], CLAVE);
}

it('crea espacios separados: lo de un colegio no se ve ni se cambia desde otro', function () {
    crearColegio($this->a, 'Colegio Uno')->assertCreated();
    crearColegio($this->b, 'Colegio Dos')->assertCreated();

    $this->getJson('/api/v1/institucion', ['X-Colegio' => $this->a])->assertOk()->assertJsonPath('nombre', 'Colegio Uno')->assertJsonPath('modo', 'cloud');
    $this->getJson('/api/v1/institucion?colegio='.$this->b)->assertOk()->assertJsonPath('nombre', 'Colegio Dos');

    // Un token del colegio A no sirve en B, aunque el administrador tenga el mismo id
    Colegio::usar($this->a);
    $token = App\Models\Usuario::first()->createToken('prueba')->plainTextToken;
    app('auth')->forgetGuards();
    $this->getJson('/api/v1/auth/yo', ['X-Colegio' => $this->a, 'Authorization' => "Bearer {$token}"])->assertOk()->assertJsonPath('usuario.usuario', 'admin@a.edu.pe');
    app('auth')->forgetGuards();
    $this->getJson('/api/v1/auth/yo', ['X-Colegio' => $this->b, 'Authorization' => "Bearer {$token}"])->assertUnauthorized();
});

it('repetir el alta del mismo colegio no duplica nada; con otro correo se rechaza', function () {
    crearColegio($this->a)->assertCreated();
    crearColegio($this->a)->assertCreated();
    expect(DB::table('usuario')->count())->toBe(1)->and(DB::table('subperiodo')->count())->toBe(4);
    $this->postJson('/api/v1/interno/colegios', ['codigo' => $this->a, 'nombre' => 'Otro', 'administrador' => 'X Y', 'correo' => 'otro@b.pe', 'contrasena' => 'Clave#Segura2026'], CLAVE)->assertConflict();
});

it('informa el colegio al que se entra sin escribir su código', function () {
    $this->getJson('/api/v1/institucion')->assertOk()->assertJsonPath('directo', null);
    config(['ayni.colegio_directo' => $this->a]);
    $this->getJson('/api/v1/institucion')->assertOk()->assertJsonPath('directo', $this->a);
});

it('las rutas internas exigen la clave', function () {
    $this->postJson('/api/v1/interno/colegios', [], ['X-Ayni-Clave' => 'otra'])->assertUnauthorized();
    $this->deleteJson("/api/v1/interno/colegios/{$this->a}")->assertUnauthorized();
});

it('pide el código del colegio, y distingue uno que no existe de uno eliminado', function () {
    $this->getJson('/api/v1/institucion')->assertOk()->assertJsonPath('modo', 'cloud')->assertJsonPath('nombre', null);
    $this->getJson('/api/v1/calendario/actual')->assertStatus(422);
    $this->getJson('/api/v1/institucion', ['X-Colegio' => 'public; drop schema x'])->assertStatus(422);
    $this->getJson('/api/v1/institucion', ['X-Colegio' => 'no-existe'])->assertNotFound();
    $this->estados[$this->a] = estadoPlan($this->a, 'ELIMINADO');
    $this->getJson('/api/v1/institucion', ['X-Colegio' => $this->a])->assertStatus(410)->assertJsonPath('espacio_eliminado', true);
});

it('con el plan vencido se consulta y se exporta, pero no se edita', function () {
    crearColegio($this->a)->assertCreated();
    $this->estados[$this->a] = estadoPlan($this->a, 'VENCIDO');
    Fabrica::como(DB::table('usuario')->value('id'));
    $this->getJson('/api/v1/admin/institucion', ['X-Colegio' => $this->a])->assertOk();
    $this->putJson('/api/v1/admin/institucion/identidad', [], ['X-Colegio' => $this->a])->assertForbidden()->assertJsonPath('plan_vencido', true);

    $r = $this->get('/api/v1/admin/plan/exportar', ['X-Colegio' => $this->a])->assertOk();
    $zip = new ZipArchive;
    $zip->open($r->baseResponse->getFile()->getPathname());
    expect($zip->getFromName('usuario.csv'))->toContain('admin@a.edu.pe')->not->toContain('password_hash')->not->toContain('$2y$')
        ->and($zip->locateName('personal_access_tokens.csv'))->toBeFalse()->and($zip->locateName('matricula.csv'))->not->toBeFalse();
    $zip->close();
});

it('aplica los cupos del plan', function () {
    crearColegio($this->a)->assertCreated();
    Fabrica::como(DB::table('usuario')->value('id'));
    $aula = fn (string $s) => $this->postJson('/api/v1/admin/aulas', ['periodo_id' => DB::table('periodo_academico')->value('id'), 'grado_id' => Fabrica::grado(), 'seccion' => $s, 'capacidad' => 30], ['X-Colegio' => $this->a]);
    $aula('A')->assertCreated();
    $aula('B')->assertStatus(422)->assertJsonPath('limite_plan', 'aulas');
});

it('si suscripciones se cae, el colegio sigue con el último estado conocido', function () {
    crearColegio($this->a)->assertCreated();
    $this->getJson('/api/v1/institucion', ['X-Colegio' => $this->a])->assertOk();
    $clave = "ayni:plan:{$this->a}";
    Cache::forever($clave, ['hasta' => 0] + Cache::get($clave));
    $this->estados = [];
    Http::swap(new Illuminate\Http\Client\Factory);
    Http::fake(fn () => Http::response('', 500));
    $this->getJson('/api/v1/institucion', ['X-Colegio' => $this->a])->assertOk();
    $this->getJson('/api/v1/institucion', ['X-Colegio' => $this->b])->assertStatus(503);
});

it('elimina el espacio completo', function () {
    crearColegio($this->a)->assertCreated();
    $this->deleteJson("/api/v1/interno/colegios/{$this->a}", [], CLAVE)->assertOk();
    expect(DB::selectOne('SELECT COUNT(*) AS n FROM pg_namespace WHERE nspname = ?', [Colegio::esquema($this->a)])->n)->toBe(0);
});

it('la carga del colegio demo es todo o nada: si se corta no queda nada y se puede repetir', function () {
    $this->estados['colegios'] = ['codigo' => $this->a];
    $cargar = fn (string $nombre) => Artisan::call('ayni:cargar-colegio', ['--colegio' => $this->a, '--nombre' => $nombre, '--clave' => 'Clave#Segura2026']);

    // Un nombre que no cabe en la columna corta la carga después de los dos SQL
    expect(fn () => $cargar(str_repeat('x', 500)))->toThrow(QueryException::class);
    expect(DB::table('rol')->exists())->toBeFalse()->and(DB::table('institucion')->exists())->toBeFalse();

    expect($cargar('Colegio Demo AYNI'))->toBe(0);
    $i = DB::table('institucion')->first();
    expect($i->nombre)->toBe('Colegio Demo AYNI')->and($i->ugel)->toBeNull()->and($i->direccion)->toBeNull();
    expect(DB::table('estudiante')->count())->toBe(535)->and(DB::table('llamada_direccion')->exists())->toBeTrue();
    expect(DB::table('usuario')->distinct()->pluck('password_hash')->every(fn ($h) => Hash::check('Clave#Segura2026', $h)))->toBeTrue();
});
