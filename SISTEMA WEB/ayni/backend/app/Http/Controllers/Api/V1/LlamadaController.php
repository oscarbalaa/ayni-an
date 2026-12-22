<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Concerns\RespondeJson;
use App\Http\Controllers\Controller;
use App\Http\Requests\Incidencias\LlamadaRequest;
use App\Servicios\Incidencias\Llamadas;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Llamadas a Dirección: el docente, de sus estudiantes; el administrador, de todos */
class LlamadaController extends Controller
{
    use RespondeJson;

    public function __construct(private readonly Llamadas $llamadas) {}

    public function index(Request $request): JsonResponse
    {
        $f = $request->validate([
            'buscar' => ['nullable', 'string', 'max:100'],
            'matricula_id' => ['nullable', 'integer'],
            'pagina' => ['nullable', 'integer', 'min:1'],
        ], ['*' => 'El filtro no es válido.']);

        return $this->json($this->llamadas->listar($request->user()->load('rol'), $f));
    }

    public function store(LlamadaRequest $request): JsonResponse
    {
        $id = $this->llamadas->registrar($request->validated(), $request->user()->load('rol'));

        return $this->json(['mensaje' => 'Llamada a Dirección registrada.', 'id' => $id], 201);
    }
}
