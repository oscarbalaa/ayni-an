import { zodResolver } from '@hookform/resolvers/zod'
import { Info, PhoneCall } from 'lucide-react'
import { useCallback, useId, useState } from 'react'
import { useForm } from 'react-hook-form'
import { useAvisos } from '@/components/ui/avisos-contexto'
import { Button } from '@/components/ui/button'
import { Campo } from '@/components/ui/campo'
import { Card } from '@/components/ui/card'
import { Casilla } from '@/components/ui/casilla'
import { EstadoVacio, Esqueleto } from '@/components/ui/estados'
import { Insignia } from '@/components/ui/insignia'
import { TablaDatos } from '@/components/ui/tabla-datos'
import { fechaCorta, hoyIso } from '@/lib/asistencia'
import { marcarErrores } from '@/lib/formularios'
import { useLlamadas, useRegistrarLlamada, type EstudianteIncidencia, type RolIncidencias } from '@/lib/incidencias'
import { esquemaLlamada, type DatosLlamada } from '@/lib/validaciones'
import { Buscador } from '../admin/estudiantes/Buscador'
import { ElegirEstudiante } from './ElegirEstudiante'

// Unidad 2: llamadas a Dirección. La IA usa cuántas tuvo el estudiante en los últimos 60 días.
export function Llamadas({ rol }: { rol: RolIncidencias }) {
  const [buscar, setBuscar] = useState('')
  const [pagina, setPagina] = useState(1)
  const { data, isPending, isError, refetch } = useLlamadas(rol, { buscar, pagina })
  const alBuscar = useCallback((v: string) => {
    setBuscar(v)
    setPagina(1)
  }, [])
  return (
    <div className="grid items-start gap-6 xl:grid-cols-[minmax(0,1fr)_26rem]">
      <Card className="flex flex-col gap-4">
        <Buscador placeholder="Nombre o código del estudiante" onBuscar={alBuscar} />
        {isPending ? (
          <Esqueleto className="h-64" />
        ) : isError ? (
          <EstadoVacio
            titulo="No se pudieron cargar las llamadas"
            accion={<Button onClick={() => refetch()}>Reintentar</Button>}
          />
        ) : (
          <TablaDatos
            filas={data.datos}
            claveFila={(l) => l.id}
            descripcion="Llamadas a Dirección"
            vacio={
              buscar ? 'Ninguna llamada coincide con la búsqueda.' : 'Aún no hay llamadas a Dirección registradas.'
            }
            paginacion={{ pagina: data.pagina, total: data.total, porPagina: data.por_pagina, onCambiar: setPagina }}
            columnas={[
              {
                clave: 'estudiante',
                titulo: 'Estudiante',
                principal: true,
                celda: (l) => (
                  <span className="block leading-tight">
                    <span className="font-bold">{l.estudiante.nombre}</span>
                    <span className="block text-sm text-texto-suave">
                      {l.aula} · {l.registrado_por}
                    </span>
                  </span>
                ),
              },
              {
                clave: 'motivo',
                titulo: 'Motivo',
                celda: (l) => (
                  <span className="block max-w-sm leading-tight">
                    {l.motivo}
                    {l.acuerdo && <span className="block text-sm text-texto-suave">Acuerdo: {l.acuerdo}</span>}
                    {l.cita_apoderado && (
                      <span className="mt-1 block">
                        <Insignia tono="info">Se citó al apoderado</Insignia>
                      </span>
                    )}
                  </span>
                ),
              },
              {
                clave: 'anio',
                titulo: 'En el año',
                celda: (l) => (
                  <Insignia tono={l.en_el_anio >= 3 ? 'peligro' : l.en_el_anio === 2 ? 'aviso' : 'neutro'}>
                    {l.en_el_anio}
                  </Insignia>
                ),
              },
              {
                clave: 'fecha',
                titulo: 'Fecha',
                celda: (l) => <span className="whitespace-nowrap">{fechaCorta(l.fecha)}</span>,
              },
            ]}
          />
        )}
      </Card>
      <Card aria-labelledby="titulo-llamada">
        <h2 id="titulo-llamada" className="mb-4 text-2xl font-black">
          Registrar llamada
        </h2>
        <Formulario rol={rol} />
      </Card>
    </div>
  )
}

const VACIO = (): DatosLlamada => ({
  matricula_id: '',
  fecha: hoyIso(),
  motivo: '',
  cita_apoderado: false,
  acuerdo: '',
})

function Formulario({ rol }: { rol: RolIncidencias }) {
  const registrar = useRegistrarLlamada(rol)
  const avisos = useAvisos()
  const idMotivo = useId()
  const [elegido, setElegido] = useState<EstudianteIncidencia | null>(null)
  const {
    register,
    handleSubmit,
    setError,
    setValue,
    reset,
    formState: { errors, isSubmitting },
  } = useForm<DatosLlamada>({ resolver: zodResolver(esquemaLlamada), defaultValues: VACIO() })
  const elegir = (e: EstudianteIncidencia | null) => {
    setElegido(e)
    setValue('matricula_id', e ? String(e.matricula_id) : '', { shouldValidate: Boolean(e) })
  }
  const guardar = handleSubmit(async (d) => {
    try {
      const r = await registrar.mutateAsync({
        ...d,
        matricula_id: Number(d.matricula_id),
        acuerdo: d.acuerdo || null,
      })
      avisos.exito(r.mensaje)
      reset(VACIO())
      setElegido(null)
    } catch (e) {
      const general = marcarErrores(e, setError, Object.keys(d))
      if (general) avisos.error(general)
    }
  })
  return (
    <form onSubmit={guardar} noValidate className="flex flex-col gap-4">
      <ElegirEstudiante rol={rol} elegido={elegido} onElegir={elegir} error={errors.matricula_id?.message} />
      <Campo etiqueta="Fecha" type="date" max={hoyIso()} error={errors.fecha?.message} {...register('fecha')} />
      <div className="flex flex-col gap-1.5">
        <label htmlFor={idMotivo} className="font-bold">
          Motivo
        </label>
        <textarea
          id={idMotivo}
          rows={3}
          maxLength={300}
          placeholder="Por qué fue llamado a Dirección…"
          aria-invalid={errors.motivo ? true : undefined}
          className="w-full rounded-xl border border-borde bg-superficie px-4 py-3 outline-none placeholder:text-texto-suave/70 focus:border-accion focus:ring-3 focus:ring-primario/20 aria-invalid:border-peligro"
          {...register('motivo')}
        />
        {errors.motivo && (
          <p role="alert" className="text-sm font-semibold text-peligro">
            {errors.motivo.message}
          </p>
        )}
      </div>
      <Casilla etiqueta="Se citó al apoderado" {...register('cita_apoderado')} />
      <Campo etiqueta="Acuerdo (opcional)" maxLength={400} error={errors.acuerdo?.message} {...register('acuerdo')} />
      <p className="flex gap-2 text-sm text-texto-suave">
        <Info className="mt-0.5 size-4 shrink-0" aria-hidden />
        El tutor recibe un aviso. La IA solo usa la cantidad y la fecha: nunca lee el motivo.
      </p>
      <Button type="submit" disabled={isSubmitting}>
        <PhoneCall className="size-5" aria-hidden /> {isSubmitting ? 'Guardando…' : 'Guardar llamada'}
      </Button>
    </form>
  )
}
