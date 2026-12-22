<?php

namespace App\Servicios\Incidencias;

use App\Exceptions\ErrorRegla;
use App\Models\Usuario;
use App\Servicios\Notificaciones;
use App\Support\Auditoria;
use App\Support\AulasDelUsuario;
use App\Support\Calendario;
use App\Support\Cursos;
use App\Support\PerfilUsuario;
use Illuminate\Support\Facades\DB;

/** Llamadas a Dirección: cuántas veces fue llamado un estudiante, por qué y qué se acordó. Es una señal de la IA */
class Llamadas
{
    public const POR_PAGINA = 10;

    public function listar(Usuario $usuario, array $f): array
    {
        $periodo = Calendario::periodoEnCurso();
        $aulas = $periodo ? AulasDelUsuario::permitidas($usuario, $periodo->id) : collect();
        $q = DB::table('llamada_direccion as l')
            ->join('matricula as m', 'm.id', '=', 'l.matricula_id')
            ->join('estudiante as e', 'e.id', '=', 'm.estudiante_id')->join('persona as p', 'p.id', '=', 'e.persona_id')
            ->join('aula as a', 'a.id', '=', 'm.aula_id')->join('grado as g', 'g.id', '=', 'a.grado_id')->join('seccion as s', 's.id', '=', 'a.seccion_id')
            ->join('usuario as ru', 'ru.id', '=', 'l.registrado_por')
            ->leftJoin('docente as rd', 'rd.usuario_id', '=', 'ru.id')->leftJoin('personal_administrativo as ra', 'ra.usuario_id', '=', 'ru.id')
            ->leftJoin('persona as rp', 'rp.id', '=', DB::raw('COALESCE(rd.persona_id, ra.persona_id)'))
            ->whereIn('m.aula_id', $aulas)
            ->when($f['matricula_id'] ?? null, fn ($q, $m) => $q->where('l.matricula_id', $m));
        if ($t = trim($f['buscar'] ?? '')) {
            $like = '%'.addcslashes($t, '%_\\').'%';
            $q->where(fn ($w) => $w->where('e.codigo', 'like', $like)
                ->orWhere(DB::raw("CONCAT(p.nombres, ' ', p.apellidos)"), 'like', $like)
                ->orWhere(DB::raw("CONCAT(p.apellidos, ' ', p.nombres)"), 'like', $like));
        }
        $pagina = $q->orderByDesc('l.fecha')->orderByDesc('l.id')->paginate(self::POR_PAGINA, [
            'l.id', 'l.fecha', 'l.motivo', 'l.cita_apoderado', 'l.acuerdo', 'l.matricula_id', 'e.codigo', 'p.nombres', 'p.apellidos',
            'g.numero', 'g.nivel', 's.nombre as seccion', 'rp.nombres as autor_nombres', 'rp.apellidos as autor_apellidos', 'ru.username as autor_usuario',
        ], 'pagina', (int) ($f['pagina'] ?? 1));
        $filas = collect($pagina->items());
        $totales = DB::table('llamada_direccion')->whereIn('matricula_id', $filas->pluck('matricula_id')->unique())
            ->selectRaw('matricula_id, COUNT(*) as total')->groupBy('matricula_id')->pluck('total', 'matricula_id');

        return [
            'datos' => $filas->map(fn ($l) => [
                'id' => $l->id, 'fecha' => $l->fecha, 'motivo' => $l->motivo, 'cita_apoderado' => (bool) $l->cita_apoderado, 'acuerdo' => $l->acuerdo,
                'estudiante' => ['matricula_id' => $l->matricula_id, 'nombre' => "{$l->nombres} {$l->apellidos}", 'codigo' => $l->codigo],
                'aula' => PerfilUsuario::nombreAula($l->numero, $l->nivel, $l->seccion),
                'en_el_anio' => (int) $totales[$l->matricula_id],
                'registrado_por' => $l->autor_nombres ? Cursos::nombreCorto($l->autor_nombres, $l->autor_apellidos) : $l->autor_usuario,
            ])->all(),
            'pagina' => $pagina->currentPage(), 'por_pagina' => $pagina->perPage(), 'total' => $pagina->total(), 'ultima_pagina' => $pagina->lastPage(),
        ];
    }

    public function registrar(array $d, Usuario $usuario): int
    {
        $periodo = Calendario::periodoEnCurso() ?? throw new ErrorRegla('No hay un periodo en curso.');
        $m = DB::table('matricula as m')->join('estudiante as e', 'e.id', '=', 'm.estudiante_id')->join('persona as p', 'p.id', '=', 'e.persona_id')
            ->where('m.id', $d['matricula_id'])->where('m.periodo_id', $periodo->id)->where('m.estado', 'ACTIVA')
            ->first(['m.id', 'm.aula_id', 'p.nombres', 'p.apellidos'])
            ?? throw new ErrorRegla('Elige un estudiante con matrícula activa.', 'matricula_id');
        abort_unless(AulasDelUsuario::permitidas($usuario, $periodo->id)->contains($m->aula_id), 403);
        if ($d['fecha'] > today()->toDateString() || $d['fecha'] < $periodo->fecha_inicio) {
            throw new ErrorRegla('La fecha no puede ser futura ni anterior al inicio del periodo.', 'fecha');
        }

        $id = DB::table('llamada_direccion')->insertGetId([
            'matricula_id' => $m->id, 'registrado_por' => $usuario->id, 'fecha' => $d['fecha'], 'motivo' => $d['motivo'],
            'cita_apoderado' => $d['cita_apoderado'] ?? false, 'acuerdo' => $d['acuerdo'] ?? null,
        ]);
        Auditoria::registrar('CREAR', 'llamada_direccion', $id, ['matricula_id' => $m->id]);
        $tutor = DB::table('aula')->join('docente', 'docente.id', '=', 'aula.tutor_docente_id')->where('aula.id', $m->aula_id)->value('docente.usuario_id');
        if ($tutor && $tutor !== $usuario->id) {
            Notificaciones::enviar([$tutor], 'INCIDENCIA_REGISTRADA', 'Llamada a Dirección en tu tutoría', "{$m->nombres} {$m->apellidos} fue llamado a Dirección: {$d['motivo']}", '/docente/incidencias?vista=direccion');
        }

        return $id;
    }
}
