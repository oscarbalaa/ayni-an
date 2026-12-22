<?php

namespace App\Http\Requests\Admin\Estructura;

use App\Http\Requests\LimpiaDatos;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Support\Arr;
use Illuminate\Validation\Rule;

/** Configuración institucional: lo que la comunidad ve en el portal */
class IdentidadRequest extends FormRequest
{
    use LimpiaDatos;

    public const IDIOMAS = ['es', 'en', 'qu'];

    public function rules(): array
    {
        return Arr::only((new InstitucionRequest)->rules(), ['nombre', 'direccion', 'telefono', 'correo']) + [
            'mision' => ['nullable', 'string', 'min:10', 'max:600'],
            'idioma' => ['required', Rule::in(self::IDIOMAS)],
        ];
    }

    public function messages(): array
    {
        return ['mision.*' => 'La misión tiene de 10 a 600 caracteres.', 'idioma.*' => 'Elige español, inglés o quechua.'] + (new InstitucionRequest)->messages();
    }
}
