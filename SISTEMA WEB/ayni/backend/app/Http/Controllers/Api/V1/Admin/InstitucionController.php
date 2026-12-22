<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Concerns\RespondeJson;
use App\Http\Controllers\Controller;
use App\Http\Requests\Admin\Estructura\IdentidadRequest;
use App\Http\Requests\Admin\Estructura\InstitucionRequest;
use App\Servicios\Archivos;
use App\Support\Auditoria;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\DB;

/** CU-06: datos del colegio y parámetros (RF-26) */
class InstitucionController extends Controller
{
    use RespondeJson;

    public function show(): JsonResponse
    {
        $institucion = DB::table('institucion')->first();
        $escala = DB::table('escala_literal')->orderBy('orden')->get(['codigo', 'descripcion', 'nota_minima', 'nota_maxima']);

        return $this->json(['institucion' => Arr::except((array) $institucion, ['created_at', 'updated_at']), 'escala' => $escala]);
    }

    public function update(InstitucionRequest $request): JsonResponse
    {
        $datos = $request->validated();
        $escala = Arr::pull($datos, 'escala');

        DB::transaction(function () use ($datos, $escala) {
            DB::table('institucion')->update($datos + ['updated_at' => now()]);
            foreach ($escala as $rango) {
                DB::table('escala_literal')->where('codigo', $rango['codigo'])
                    ->update(['nota_minima' => $rango['nota_minima'], 'nota_maxima' => $rango['nota_maxima']]);
            }
            Auditoria::registrar('ACTUALIZAR', 'institucion', DB::table('institucion')->value('id'), $datos + ['escala' => $escala]);
        });

        return $this->json(['mensaje' => 'Datos del colegio guardados.'] + $this->show()->getData(true));
    }

    /** Configuración institucional: lo que se ve en el portal */
    public function identidad(IdentidadRequest $request): JsonResponse
    {
        $datos = $request->validated();
        DB::transaction(function () use ($datos) {
            DB::table('institucion')->update($datos);
            Auditoria::registrar('ACTUALIZAR', 'institucion', DB::table('institucion')->value('id'), $datos);
        });

        return $this->json(['mensaje' => 'Configuración guardada.'] + $this->show()->getData(true));
    }

    public function logo(Request $request, Archivos $archivos): JsonResponse
    {
        $request->validate(['logo' => ['required', 'file']], ['logo.*' => 'Elige la imagen del logo.']);
        $archivos->validarLogo($request->file('logo'));
        $this->cambiarLogo($archivos->guardar($request->file('logo'), 'logos', $request->user()->id), $archivos);

        return $this->json(['mensaje' => 'Logo actualizado.'] + $this->show()->getData(true));
    }

    public function quitarLogo(Archivos $archivos): JsonResponse
    {
        $this->cambiarLogo(null, $archivos);

        return $this->json(['mensaje' => 'Logo quitado.'] + $this->show()->getData(true));
    }

    private function cambiarLogo(?int $nuevo, Archivos $archivos): void
    {
        $anterior = DB::table('institucion')->value('logo_id');
        DB::table('institucion')->update(['logo_id' => $nuevo]);
        if ($anterior) {
            $archivos->borrar($anterior);
        }
        Auditoria::registrar('CAMBIAR_LOGO', 'institucion', DB::table('institucion')->value('id'));
    }
}
