<?php

namespace App\Console\Commands;

use App\Http\Controllers\Api\V1\Nube\SuscripcionController;
use App\Models\Rol;
use App\Models\Usuario;
use Illuminate\Console\Command;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Routing\Route;
use Illuminate\Support\Facades\Route as Rutas;
use Illuminate\Support\Str;
use ReflectionMethod;
use Throwable;

/** Contrato OpenAPI del servicio académico, sacado de las rutas y sus validaciones: no se escribe a mano */
class GenerarOpenApi extends Command
{
    protected $signature = 'ayni:openapi {salida=../docs/api/academico.json}';

    protected $description = 'Genera el contrato OpenAPI 3.1 a partir de las rutas y los Form Request';

    /** Acciones que validan en un método auxiliar */
    private const APARTE = [
        'admin.matriculas.anular' => ['motivo' => 'required|string|min:10|max:300'],
        'admin.matriculas.retirar' => ['motivo' => 'required|string|min:10|max:300'],
        'admin.plan.comprar' => SuscripcionController::COMPRA,
    ];

    public function handle(): int
    {
        $rutas = [];
        foreach (Rutas::getRoutes() as $ruta) {
            if (! str_starts_with($ruta->uri(), 'api/v1') || $ruta->isFallback) {
                continue;
            }
            foreach (array_diff($ruta->methods(), ['HEAD']) as $metodo) {
                $rutas['/'.$ruta->uri()][strtolower($metodo)] = $this->operacion($ruta, $metodo);
            }
        }
        ksort($rutas);
        $documento = [
            'openapi' => '3.1.0',
            'info' => ['title' => 'AYNI · Servicio académico', 'version' => config('ayni.version'), 'description' => 'API REST de AYNI. En la versión Cloud cada petición lleva el código del colegio en `X-Colegio`. Los errores responden `mensaje` y, si aplica, `errores` por campo.'],
            'servers' => [['url' => '/']],
            'paths' => $rutas,
            'components' => [
                'securitySchemes' => [
                    'sesion' => ['type' => 'http', 'scheme' => 'bearer', 'description' => 'Token que entrega POST /api/v1/auth/ingresar'],
                    'claveInterna' => ['type' => 'apiKey', 'in' => 'header', 'name' => 'X-Ayni-Clave', 'description' => 'Solo entre microservicios'],
                ],
                'parameters' => ['Colegio' => ['name' => 'X-Colegio', 'in' => 'header', 'description' => 'Código del colegio (solo en la versión Cloud)', 'schema' => ['type' => 'string']]],
                'schemas' => ['Error' => ['type' => 'object', 'properties' => ['mensaje' => ['type' => 'string'], 'errores' => ['type' => 'object', 'additionalProperties' => ['type' => 'array', 'items' => ['type' => 'string']]]]]],
            ],
        ];
        $archivo = base_path($this->argument('salida'));
        @mkdir(dirname($archivo), 0775, true);
        file_put_contents($archivo, json_encode($documento, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR)."\n");
        $this->info(count($rutas).' rutas en '.$archivo);

        return self::SUCCESS;
    }

    private function operacion(Route $ruta, string $metodo): array
    {
        $partes = array_slice(explode('/', $ruta->uri()), 2);
        $intermedios = implode(' ', array_map('strval', $ruta->gatherMiddleware()));
        $rol = preg_match('/(?:VerificarRol|\brol):(\w+)/', $intermedios, $r) ? $r[1] : null;
        $sesion = str_contains($intermedios, 'sanctum');
        $interna = str_contains($intermedios, 'ClaveInterna') || str_contains($intermedios, 'interno');
        [$resumen, $campos] = $this->controlador($ruta, $metodo);

        $o = [
            'tags' => [$partes[0] ?? 'general'],
            'operationId' => ($ruta->getName() ?? Str::slug($ruta->uri(), '.')).'.'.strtolower($metodo),
            'summary' => $resumen,
        ];
        if ($rol) {
            $o['description'] = 'Rol: '.$rol;
        }
        $o['parameters'] = array_map(fn ($p) => ['name' => rtrim($p, '?'), 'in' => 'path', 'required' => true, 'schema' => ['type' => 'string']], $ruta->parameterNames());
        if (! $interna) {
            $o['parameters'][] = ['$ref' => '#/components/parameters/Colegio'];
        }
        if ($campos && $metodo === 'GET') {
            foreach ($campos['properties'] as $nombre => $esquema) {
                $o['parameters'][] = ['name' => $nombre, 'in' => 'query', 'required' => in_array($nombre, $campos['required'] ?? [], true), 'schema' => $esquema];
            }
        } elseif ($campos) {
            $tipo = str_contains(json_encode($campos), '"binary"') ? 'multipart/form-data' : 'application/json';
            $o['requestBody'] = ['required' => true, 'content' => [$tipo => ['schema' => $campos]]];
        }
        $error = fn (string $d) => ['description' => $d, 'content' => ['application/json' => ['schema' => ['$ref' => '#/components/schemas/Error']]]];
        $o['responses'] = ['2XX' => ['description' => 'Correcto']];
        if ($sesion || $interna) {
            $o['security'] = [[$interna ? 'claveInterna' : 'sesion' => []]];
            $o['responses']['401'] = $error($interna ? 'Clave interna no válida' : 'Sesión vencida o sin iniciar');
        }
        if ($rol) {
            $o['responses']['403'] = $error('El rol no tiene permiso o el plan venció');
        }
        if ($campos) {
            $o['responses']['422'] = $error('Datos no válidos');
        }

        return $o;
    }

    /** Resumen legible y campos que valida la acción */
    private function controlador(Route $ruta, string $metodo): array
    {
        $verbos = ['index' => 'Listar', 'show' => 'Ver', 'store' => 'Registrar', 'update' => 'Actualizar', 'destroy' => 'Eliminar', '__invoke' => 'Consultar'];
        if (! is_string($ruta->getAction('uses'))) {
            return ['Verificar', null];
        }
        [$clase, $accion] = Str::parseCallback($ruta->getAction('uses'), '__invoke');
        $recurso = Str::of(class_basename($clase))->beforeLast('Controller')->headline()->lower();
        $resumen = isset($verbos[$accion]) ? "{$verbos[$accion]} {$recurso}" : Str::of($accion)->headline()->lower()->ucfirst()." ({$recurso})";

        $m = new ReflectionMethod($clase, $accion);
        foreach ($m->getParameters() as $p) {
            $tipo = $p->getType()?->getName();
            if ($tipo && is_subclass_of($tipo, FormRequest::class)) {
                try {
                    $peticion = $tipo::create('/'.$ruta->uri(), $metodo);
                    $usuario = (new Usuario)->forceFill(['id' => 0, 'username' => ''])->setRelation('rol', (new Rol)->forceFill(['codigo' => 'ADMIN']));
                    $peticion->setContainer(app())->setRouteResolver(fn () => $ruta)->setUserResolver(fn () => $usuario);
                    $ruta->bind($peticion);

                    return [(string) $resumen, $this->esquema(app()->call([$peticion, 'rules']))];
                } catch (Throwable $e) {
                    $this->warn($tipo.': '.$e->getMessage());

                    return [(string) $resumen, null];
                }
            }
        }

        return [(string) $resumen, $this->desdeCodigo($m) ?? (isset(self::APARTE[$ruta->getName()]) ? $this->esquema(self::APARTE[$ruta->getName()]) : null)];
    }

    /** Reglas escritas dentro del método: se leen los nombres y las reglas de texto */
    private function desdeCodigo(ReflectionMethod $m): ?array
    {
        $codigo = implode('', array_slice(file($m->getFileName()), $m->getStartLine() - 1, $m->getEndLine() - $m->getStartLine() + 1));
        if (! preg_match('/(?:validate\(|validar\(\$\w+, )((?:self::[A-Z]+(?: \+ )?)*)(\[(?:[^\[\]]|(?2))*\])?/', $codigo, $v)) {
            return null;
        }
        $constante = fn (string $n) => $m->getDeclaringClass()->getConstant($n) ?: [];
        $reglas = [];
        preg_match_all('/self::([A-Z]+)/', $v[1], $conjuntos);
        foreach ($conjuntos[1] as $n) {
            $reglas += $constante($n);
        }
        preg_match_all("/'([\w.*]+)' => (\[(?:[^\[\]]|(?2))*\]|self::([A-Z]+)\['(\w+)'\])/", $v[2] ?? '', $lineas, PREG_SET_ORDER);
        foreach ($lineas as $l) {
            $reglas[$l[1]] = isset($l[3]) ? $constante($l[3])[$l[4]] : (preg_match_all("/'([^']+)'/", $l[2], $t) ? $t[1] : []);
        }

        return $this->esquema($reglas);
    }

    private function esquema(array $reglas): ?array
    {
        $propiedades = $requeridos = [];
        foreach ($reglas as $campo => $lista) {
            $lista = array_filter(is_string($lista) ? explode('|', $lista) : $lista, 'is_string');
            if (str_contains((string) $campo, '.') || in_array('prohibited', $lista, true)) {
                continue;
            }
            $propiedades[$campo] = $this->tipo($lista);
            if (array_intersect(['required', 'accepted'], $lista)) {
                $requeridos[] = $campo;
            }
        }

        return $propiedades ? array_filter(['type' => 'object', 'properties' => $propiedades, 'required' => $requeridos]) : null;
    }

    private function tipo(array $reglas): array
    {
        $r = [];
        foreach ($reglas as $regla) {
            [$n, $v] = array_pad(explode(':', $regla, 2), 2, '');
            $r[$n] = $v;
        }
        $tipo = match (true) {
            isset($r['integer']) => 'integer', isset($r['numeric']) => 'number', isset($r['boolean']) || isset($r['accepted']) => 'boolean', isset($r['array']) => 'array', default => 'string',
        };
        $e = ['type' => isset($r['nullable']) ? [$tipo, 'null'] : $tipo];
        if (isset($r['file']) || isset($r['image'])) {
            return ['type' => 'string', 'format' => 'binary'];
        }
        if ($tipo === 'array') {
            $e['items'] = (object) [];
        }
        if (isset($r['date_format']) || isset($r['date'])) {
            $e['format'] = 'date';
        }
        if (! empty($r['in'])) {
            $e['enum'] = array_map(fn ($x) => trim($x, '"'), explode(',', $r['in']));
        }
        $limites = ['string' => ['minLength', 'maxLength'], 'array' => ['minItems', 'maxItems']][$tipo] ?? ['minimum', 'maximum'];
        [$min, $max] = isset($r['between']) ? explode(',', $r['between']) : [$r['min'] ?? null, $r['max'] ?? null];
        foreach ([$limites[0] => $min, $limites[1] => $max] as $clave => $valor) {
            if (is_numeric($valor)) {
                $e[$clave] = $valor + 0;
            }
        }

        return $e;
    }
}
