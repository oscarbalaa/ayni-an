<?php

namespace App\Http\Controllers\Api\V1\Nube;

use App\Http\Controllers\Concerns\RespondeJson;
use App\Http\Controllers\Controller;
use App\Servicios\Nube\Colegio;
use App\Servicios\Nube\Espacios;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Rutas internas: las llama el servicio de suscripciones al activar o eliminar un colegio */
class EspacioController extends Controller
{
    use RespondeJson;

    public function store(Request $request, Espacios $espacios): JsonResponse
    {
        $d = $request->validate([
            'codigo' => ['required', 'string', 'max:40', 'regex:'.Colegio::CODIGO],
            'nombre' => ['required', 'string', 'max:150'],
            'administrador' => ['required', 'string', 'max:120'],
            'correo' => ['required', 'string', 'max:60'],
            'contrasena' => ['required', 'string', 'min:12', 'max:64'],
        ]);
        $espacios->crear($d);

        return $this->json(['mensaje' => 'Espacio creado.'], 201);
    }

    public function destroy(string $codigo, Espacios $espacios): JsonResponse
    {
        $espacios->eliminar($codigo);

        return $this->json(['mensaje' => 'Espacio eliminado.']);
    }
}
