<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Concerns\RespondeJson;
use App\Http\Controllers\Controller;
use App\Servicios\Archivos;
use App\Servicios\Nube\Colegio;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;

/** Lo que cualquiera ve del colegio antes de ingresar: nombre, logo, misión, contacto e idioma */
class PortalController extends Controller
{
    use RespondeJson;

    public function show(): JsonResponse
    {
        if (! Colegio::listo()) {
            return $this->json(['modo' => 'cloud', 'codigo' => null, 'nombre' => null, 'direccion' => null, 'telefono' => null, 'correo' => null, 'mision' => null, 'idioma' => 'es', 'logo' => null, 'directo' => config('ayni.colegio_directo')]);
        }
        $i = DB::table('institucion')->first(['nombre', 'direccion', 'telefono', 'correo', 'mision', 'idioma', 'logo_id']);

        return $this->json([
            'modo' => Colegio::esNube() ? 'cloud' : 'web',
            'codigo' => Colegio::codigo(),
            'nombre' => $i->nombre, 'direccion' => $i->direccion, 'telefono' => $i->telefono, 'correo' => $i->correo,
            'mision' => $i->mision, 'idioma' => $i->idioma,
            // El número cambia con cada logo: así el navegador puede guardar la imagen
            'logo' => $i->logo_id,
        ]);
    }

    public function logo(Archivos $archivos): Response
    {
        $logo = DB::table('archivo')->find(DB::table('institucion')->value('logo_id')) ?? abort(404);

        return response($archivos->contenido($logo) ?? abort(404), 200, ['Content-Type' => $logo->tipo_mime, 'Cache-Control' => 'public, max-age=86400']);
    }
}
