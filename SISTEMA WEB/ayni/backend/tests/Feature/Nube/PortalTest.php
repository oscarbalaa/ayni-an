<?php

use Database\Seeders\CatalogosSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Tests\Soporte\Fabrica;

// RF-74, RF-76, RF-81, RF-82: identidad configurable del colegio

uses(RefreshDatabase::class);

beforeEach(function () {
    $this->seed(CatalogosSeeder::class);
    Storage::fake('local');
    $this->datos = ['nombre' => 'Colegio Los Andes', 'direccion' => 'Av. Los Andes 125', 'telefono' => '943218765', 'correo' => 'contacto@losandes.edu.pe', 'mision' => 'Formamos personas íntegras.', 'idioma' => 'qu'];
});

it('el administrador cambia la identidad y el portal la muestra sin sesión', function () {
    Fabrica::comoAdmin();
    $this->putJson('/api/v1/admin/institucion/identidad', $this->datos)->assertOk();
    $this->getJson('/api/v1/institucion')->assertOk()->assertJson($this->datos + ['modo' => 'web', 'codigo' => null, 'logo' => null]);
    expect(DB::table('auditoria')->where('entidad', 'institucion')->exists())->toBeTrue();
});

it('valida idioma y misión', function () {
    Fabrica::comoAdmin();
    $this->putJson('/api/v1/admin/institucion/identidad', ['idioma' => 'fr', 'mision' => 'corta'] + $this->datos)->assertStatus(422)->assertJsonStructure(['errores' => ['idioma', 'mision']]);
});

it('sube, muestra, reemplaza y quita el logo', function () {
    Fabrica::comoAdmin();
    $this->post('/api/v1/admin/institucion/logo', ['logo' => UploadedFile::fake()->image('logo.png', 60, 60)], ['Accept' => 'application/json'])->assertOk();
    $this->get('/api/v1/institucion/logo')->assertOk()->assertHeader('Content-Type', 'image/png');
    $this->post('/api/v1/admin/institucion/logo', ['logo' => UploadedFile::fake()->image('logo.jpg', 60, 60)], ['Accept' => 'application/json'])->assertOk();
    expect(DB::table('archivo')->count())->toBe(1);
    $this->deleteJson('/api/v1/admin/institucion/logo')->assertOk();
    $this->get('/api/v1/institucion/logo')->assertNotFound();
    expect(Storage::disk('local')->allFiles())->toBe([]);
});

it('rechaza un logo que no es imagen o pesa más de 2 MB', function () {
    Fabrica::comoAdmin();
    foreach ([UploadedFile::fake()->createWithContent('logo.png', '<svg onload="alert(1)"/>'), UploadedFile::fake()->image('logo.png')->size(2100)] as $archivo) {
        $this->post('/api/v1/admin/institucion/logo', ['logo' => $archivo], ['Accept' => 'application/json'])->assertStatus(422)->assertJsonStructure(['errores' => ['logo']]);
    }
});

it('con el servicio de archivos, el logo se guarda y se lee por él', function () {
    config(['ayni.servicios.archivos' => 'http://archivos.prueba']);
    $guardados = [];
    Http::fake(function ($r) use (&$guardados) {
        if ($r->method() === 'PUT') {
            $guardados[$r->url()] = $r->body();

            return Http::response(['mensaje' => 'ok'], 201);
        }
        if ($r->method() === 'DELETE') {
            unset($guardados[$r->url()]);

            return Http::response(['mensaje' => 'ok']);
        }

        return isset($guardados[$r->url()]) ? Http::response($guardados[$r->url()]) : Http::response([], 404);
    });
    Fabrica::comoAdmin();
    $imagen = UploadedFile::fake()->image('logo.png', 40, 40);
    $bytes = file_get_contents($imagen->getRealPath());
    $this->post('/api/v1/admin/institucion/logo', ['logo' => $imagen], ['Accept' => 'application/json'])->assertOk();
    expect(array_key_first($guardados))->toStartWith('http://archivos.prueba/v1/archivos/web/logos/')
        ->and($this->get('/api/v1/institucion/logo')->assertOk()->getContent())->toBe($bytes);
    $this->deleteJson('/api/v1/admin/institucion/logo')->assertOk();
    expect($guardados)->toBe([]);
});

it('en la versión web no existen planes, compras ni rutas internas', function () {
    $this->getJson('/api/v1/nube/planes')->assertNotFound();
    $this->postJson('/api/v1/interno/colegios')->assertNotFound();
    Fabrica::comoAdmin();
    $this->getJson('/api/v1/admin/plan')->assertNotFound();
});

it('cada respuesta lleva su identificador de traza', function () {
    $this->getJson('/api/v1/institucion', ['X-Request-ID' => 'traza-de-prueba-1'])->assertHeader('X-Request-ID', 'traza-de-prueba-1');
    expect($this->getJson('/api/v1/institucion', ['X-Request-ID' => "mala\ntraza"])->headers->get('X-Request-ID'))->toMatch('/^[0-9a-f-]{36}$/');
});
