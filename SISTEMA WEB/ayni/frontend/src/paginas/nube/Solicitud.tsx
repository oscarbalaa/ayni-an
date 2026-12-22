import { zodResolver } from '@hookform/resolvers/zod'
import { CircleCheck } from 'lucide-react'
import { useId, useState } from 'react'
import { useForm } from 'react-hook-form'
import { useSearchParams } from 'react-router'
import { Button } from '@/components/ui/button'
import { Campo } from '@/components/ui/campo'
import { Card } from '@/components/ui/card'
import { enviar } from '@/lib/api'
import { marcarErrores } from '@/lib/formularios'
import { esquemaSolicitud, type DatosSolicitud } from '@/lib/validaciones'
import { AvisoFormulario } from '../publicas/PantallaAcceso'
import { Marco } from './Marco'

const TIPOS = {
  piloto: ['PILOTO', 'Solicita un piloto', 'Piloto de 30 días en un grado, con tus propias equivalencias.'],
  demo: ['DEMO', 'Agenda una demo', 'Te mostramos AYNI en una reunión de 20 minutos.'],
  soporte: ['SOPORTE', 'Contacta a soporte', 'Cuéntanos qué pasó. Respondemos en horario hábil.'],
} as const

export default function Solicitud() {
  const [parametros] = useSearchParams()
  const pedido = parametros.get('tipo') ?? ''
  const [tipo, titulo, detalle] = TIPOS[pedido in TIPOS ? (pedido as keyof typeof TIPOS) : 'demo']
  const id = useId()
  const [listo, setListo] = useState<string | null>(null)
  const [aviso, setAviso] = useState<string | null>(null)
  const {
    register,
    handleSubmit,
    setError,
    formState: { errors, isSubmitting },
  } = useForm<DatosSolicitud>({
    resolver: zodResolver(esquemaSolicitud),
    defaultValues: { institucion: '', nombre: '', correo: '', mensaje: '' },
  })
  const guardar = handleSubmit(async (d) => {
    setAviso(null)
    try {
      setListo(
        (await enviar<{ mensaje: string }>('/nube/solicitudes', { ...d, tipo, mensaje: d.mensaje || null })).mensaje,
      )
    } catch (e) {
      setAviso(marcarErrores(e, setError, Object.keys(d)))
    }
  })
  return (
    <Marco titulo={titulo} detalle={detalle} volver={{ a: '/', texto: 'Volver al inicio' }}>
      <Card className="max-w-2xl">
        {listo ? (
          <p role="status" className="flex items-center gap-3 text-lg">
            <CircleCheck className="size-8 shrink-0 text-exito" aria-hidden /> {listo}
          </p>
        ) : (
          <form onSubmit={guardar} noValidate className="flex flex-col gap-4">
            {aviso && <AvisoFormulario>{aviso}</AvisoFormulario>}
            <Campo
              etiqueta="Nombre de la institución"
              maxLength={150}
              error={errors.institucion?.message}
              {...register('institucion')}
            />
            <Campo etiqueta="Tu nombre" maxLength={120} error={errors.nombre?.message} {...register('nombre')} />
            <Campo
              etiqueta="Correo"
              type="email"
              maxLength={60}
              error={errors.correo?.message}
              {...register('correo')}
            />
            <div className="flex flex-col gap-1.5">
              <label htmlFor={id} className="font-bold">
                Mensaje (opcional)
              </label>
              <textarea
                id={id}
                rows={4}
                maxLength={500}
                className="w-full rounded-xl border border-borde bg-superficie px-4 py-3 outline-none focus:border-accion focus:ring-3 focus:ring-primario/20"
                {...register('mensaje')}
              />
            </div>
            <Button type="submit" disabled={isSubmitting} className="self-end">
              {isSubmitting ? 'Enviando…' : 'Enviar solicitud'}
            </Button>
          </form>
        )}
      </Card>
    </Marco>
  )
}
