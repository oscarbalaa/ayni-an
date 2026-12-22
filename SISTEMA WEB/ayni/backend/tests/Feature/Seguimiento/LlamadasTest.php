<?php

use Database\Seeders\CatalogosSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Tests\Soporte\DatosRiesgo;
use Tests\Soporte\Fabrica;

// RF-69: llamadas a Dirección, señal de la IA

uses(RefreshDatabase::class);

beforeEach(function () {
    $this->seed(CatalogosSeeder::class);
    Carbon::setTestNow('2026-06-10 10:00:00');
    $this->e = Fabrica::aulaConCursos();
    DatosRiesgo::tutor($this->e, $this->e->otroProfe);
    $this->datos = ['matricula_id' => $this->e->alumnos['Quispe Mendoza']->matricula, 'fecha' => '2026-06-09', 'motivo' => 'Salió del aula sin permiso.', 'cita_apoderado' => true, 'acuerdo' => 'Reunión con la familia el lunes.'];
    Fabrica::como($this->e->profe);
});

afterEach(fn () => Carbon::setTestNow());

it('registra, avisa al tutor, deja auditoría y cuenta las del año', function () {
    $id = $this->postJson('/api/v1/docente/llamadas', $this->datos)->assertCreated()->json('id');
    $this->postJson('/api/v1/docente/llamadas', ['fecha' => '2026-06-10'] + $this->datos)->assertCreated();

    expect(DB::table('llamada_direccion')->find($id))->registrado_por->toBe($this->e->profe)->cita_apoderado->toBeTrue()
        ->and(DB::table('notificacion')->where('usuario_id', $this->e->otroProfe)->count())->toBe(2)
        ->and(DB::table('auditoria')->where('entidad', 'llamada_direccion')->count())->toBe(2);

    Fabrica::como($this->e->admin);
    $this->getJson('/api/v1/admin/llamadas?buscar=quispe')->assertOk()->assertJsonPath('total', 2)
        ->assertJsonPath('datos.0.en_el_anio', 2)->assertJsonPath('datos.0.fecha', '2026-06-10')->assertJsonPath('datos.0.acuerdo', 'Reunión con la familia el lunes.');
});

it('valida los datos', function (array $cambio, string $campo) {
    $this->postJson('/api/v1/docente/llamadas', $cambio + $this->datos)->assertStatus(422)->assertJsonStructure(['errores' => [$campo]]);
})->with([
    'motivo corto' => [['motivo' => 'mal'], 'motivo'],
    'fecha futura' => [['fecha' => '2026-06-11'], 'fecha'],
    'antes del periodo' => [['fecha' => '2026-01-10'], 'fecha'],
    'estudiante inexistente' => [['matricula_id' => 999999], 'matricula_id'],
]);

it('un docente ajeno no registra ni ve las de otra aula', function () {
    $this->postJson('/api/v1/docente/llamadas', $this->datos)->assertCreated();
    Fabrica::como(Fabrica::cuenta('DOCENTE', '43333333'));
    $this->postJson('/api/v1/docente/llamadas', $this->datos)->assertForbidden();
    $this->getJson('/api/v1/docente/llamadas')->assertOk()->assertJsonPath('total', 0);
});
