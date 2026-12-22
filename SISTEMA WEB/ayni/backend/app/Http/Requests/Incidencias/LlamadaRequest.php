<?php

namespace App\Http\Requests\Incidencias;

use App\Http\Requests\LimpiaDatos;
use Illuminate\Foundation\Http\FormRequest;

/** Llamada a Dirección de un estudiante */
class LlamadaRequest extends FormRequest
{
    use LimpiaDatos;

    public function rules(): array
    {
        return [
            'matricula_id' => ['required', 'integer'],
            'fecha' => ['required', 'date_format:Y-m-d'],
            'motivo' => ['required', 'string', 'min:10', 'max:300'],
            'cita_apoderado' => ['nullable', 'boolean'],
            'acuerdo' => ['nullable', 'string', 'min:5', 'max:400'],
        ];
    }

    public function messages(): array
    {
        return [
            'matricula_id.*' => 'Elige al estudiante.',
            'fecha.*' => 'Ingresa una fecha válida.',
            'motivo.*' => 'Describe el motivo en 10 a 300 caracteres.',
            'cita_apoderado.*' => 'Indica si se citó al apoderado.',
            'acuerdo.*' => 'El acuerdo tiene de 5 a 400 caracteres.',
        ];
    }
}
