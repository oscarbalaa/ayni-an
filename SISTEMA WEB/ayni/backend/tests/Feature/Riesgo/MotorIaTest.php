<?php

use App\Servicios\Riesgo\Riesgo;
use Database\Seeders\CatalogosSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Tests\Soporte\DatosRiesgo;
use Tests\Soporte\Fabrica;

// RF-70 a RF-73: la IA reemplaza a las reglas, que quedan de respaldo

uses(RefreshDatabase::class);

beforeEach(function () {
    $this->seed(CatalogosSeeder::class);
    Carbon::setTestNow('2026-06-10 10:00:00');
    config(['ayni.servicios.ia' => 'http://ia.prueba', 'ayni.clave_interna' => 'clave-de-prueba']);
    $this->e = Fabrica::aulaConCursos();
    DatosRiesgo::tutor($this->e, $this->e->otroProfe);
    $this->quispe = $this->e->alumnos['Quispe Mendoza']->matricula;
    DatosRiesgo::clases($this->e->mat, $this->e->b2, 10, [$this->quispe => 4]);
});

afterEach(fn () => Carbon::setTestNow());

/** La IA de prueba marca en ALTO a la matrícula indicada y en BAJO a las demás */
function simularIa(int $alto): void
{
    Http::fake([
        'ia.prueba/v1/modelo' => Http::response(['algoritmo' => 'Árboles de prueba', 'metricas_prueba' => ['pr_auc' => 0.5]]),
        'ia.prueba/v1/predicciones' => fn ($r) => Http::response(['modelo' => 'riesgo_bimestral', 'version' => 'prueba', 'predicciones' => array_map(fn ($e) => [
            'ref' => $e['ref'], 'nivel' => $e['ref'] === (string) $alto ? 'ALTO' : 'BAJO', 'probabilidad' => $e['ref'] === (string) $alto ? 0.8 : 0.05,
            'factores' => [['variable' => 'asistencia', 'contribucion' => 2.0], ['variable' => 'conducta', 'contribucion' => -0.2]],
        ], $r['estudiantes'])]),
    ]);
}

it('guarda predicción, factores que suman la diferencia, alerta y consumo; y registra el modelo que respondió', function () {
    simularIa($this->quispe);
    $r = app(Riesgo::class)->recalcular();
    expect($r)->evaluados->toBe(3)->ALTO->toBe(1)->alertas->toBe(1);

    $p = DB::table('prediccion_riesgo')->where('matricula_id', $this->quispe)->sole();
    $modelo = DB::table('modelo_ml')->find($p->modelo_id);
    expect($modelo)->nombre->toBe('riesgo_bimestral')->activo->toBeTrue()
        ->and(DB::table('modelo_ml')->where('activo', true)->count())->toBe(1);

    // logit(0,8) − 1,8 = −0,4137 → caso promedio 39,8 %: las contribuciones suman 40,2 puntos
    $promedio = 1 / (1 + exp(1.8 - log(4)));
    expect((float) DB::table('factor_riesgo')->where('prediccion_id', $p->id)->sum('contribucion'))->toEqualWithDelta(0.8 - $promedio, 0.0005)
        ->and((float) DB::table('factor_riesgo')->where('prediccion_id', $p->id)->where('variable', 'conducta')->value('contribucion'))->toBeLessThan(0)
        ->and(DB::table('recomendacion')->where('prediccion_id', $p->id)->count())->toBe(1);

    // Recalcular la misma semana no gasta más cupo ni duplica la predicción
    app(Riesgo::class)->recalcular();
    expect(DB::table('uso_prediccion')->count())->toBe(3)->and(DB::table('prediccion_riesgo')->count())->toBe(3);
});

it('no envía datos personales a la IA', function () {
    simularIa($this->quispe);
    app(Riesgo::class)->recalcular();
    Http::assertSent(function ($r) {
        if (! str_ends_with($r->url(), '/predicciones')) {
            return false;
        }
        $cuerpo = $r->body();

        return $r->hasHeader('X-Ayni-Clave', 'clave-de-prueba') && ! str_contains($cuerpo, 'Quispe') && ! str_contains($cuerpo, 'E-2026') && ! str_contains($cuerpo, 'nombre');
    });
});

it('si la IA no responde usa las reglas; y si ya había predicción de la IA, la conserva', function () {
    Http::fake(fn () => throw new ConnectionException('sin red'));
    expect(app(Riesgo::class)->recalcular())->evaluados->toBe(3);
    expect(DB::table('prediccion_riesgo as p')->join('modelo_ml as m', 'm.id', '=', 'p.modelo_id')->distinct()->pluck('m.nombre')->all())->toBe(['reglas'])
        ->and(DB::table('uso_prediccion')->count())->toBe(0);

    expect(app(Riesgo::class)->recalcular())->evaluados->toBe(0);
});

it('sin clases ni notas no hay predicción', function () {
    simularIa($this->quispe);
    DB::table('asistencia')->where('matricula_id', '!=', $this->quispe)->delete();
    expect(app(Riesgo::class)->recalcular())->evaluados->toBe(1);
});
