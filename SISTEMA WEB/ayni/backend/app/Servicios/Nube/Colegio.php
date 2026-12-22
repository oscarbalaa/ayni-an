<?php

namespace App\Servicios\Nube;

use Illuminate\Support\Facades\DB;

/**
 * El colegio de la petición. En la versión Cloud cada colegio tiene su propio esquema de PostgreSQL
 * (c_<código>); en la versión web hay uno solo y nada de esto se usa.
 */
class Colegio
{
    public const CODIGO = '/^[a-z0-9]+(-[a-z0-9]+)*$/D';

    private static ?string $codigo = null;

    public static function esNube(): bool
    {
        return config('ayni.modo') === 'cloud';
    }

    public static function codigo(): ?string
    {
        return self::$codigo;
    }

    /** ¿Ya se sabe en qué esquema consultar? */
    public static function listo(): bool
    {
        return ! self::esNube() || self::$codigo !== null;
    }

    public static function valido(mixed $codigo): bool
    {
        return is_string($codigo) && strlen($codigo) <= 40 && preg_match(self::CODIGO, $codigo) === 1;
    }

    public static function esquema(?string $codigo = null): string
    {
        $codigo ??= self::$codigo;

        return $codigo === null ? 'web' : 'c_'.str_replace('-', '_', $codigo);
    }

    /** Desde aquí toda consulta va al esquema del colegio y a ningún otro */
    public static function usar(string $codigo): void
    {
        abort_unless(self::valido($codigo), 422);
        config(['database.connections.pgsql.search_path' => self::esquema($codigo)]);
        DB::purge('pgsql');
        self::$codigo = $codigo;
    }

    public static function olvidar(): void
    {
        self::$codigo = null;
    }

    /** Separa por colegio lo que se guarda en caché */
    public static function clave(string $clave): string
    {
        return self::$codigo === null ? $clave : self::$codigo.':'.$clave;
    }
}
