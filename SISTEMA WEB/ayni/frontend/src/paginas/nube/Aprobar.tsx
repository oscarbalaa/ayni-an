import { CircleCheck, Copy } from 'lucide-react'
import { useEffect, useState } from 'react'
import { useSearchParams } from 'react-router'
import { Button } from '@/components/ui/button'
import { Campo } from '@/components/ui/campo'
import { Cargando } from '@/components/ui/estados'
import { enviar, type ErrorApi } from '@/lib/api'
import { AvisoFormulario, PantallaAcceso } from '../publicas/PantallaAcceso'
import { Dato } from './Marco'

type Solicitud = { institucion: string; administrador: string; correo: string; plan: string }
type Aceptada = { institucion: string; correo: string; enviado: boolean; enlace: string }

// Aceptar un colegio nuevo. Se abre desde el correo; abrir el enlace no acepta nada, hay que pulsar el botón.
export default function Aprobar() {
  const [parametros] = useSearchParams()
  const token = parametros.get('token') ?? ''
  const [solicitud, setSolicitud] = useState<Solicitud | null>(null)
  const [aceptada, setAceptada] = useState<Aceptada | null>(null)
  const [aviso, setAviso] = useState<string | null>(null)
  const [ocupado, setOcupado] = useState(false)
  const [copiado, setCopiado] = useState(false)

  useEffect(() => {
    enviar<Solicitud>('/nube/aprobaciones/ver', { token })
      .then(setSolicitud)
      .catch((e: ErrorApi) => setAviso(e.message))
  }, [token])

  const aceptar = async () => {
    setOcupado(true)
    setAviso(null)
    try {
      setAceptada(await enviar<Aceptada>('/nube/aprobaciones', { token }))
    } catch (e) {
      setAviso((e as ErrorApi).message)
    }
    setOcupado(false)
  }

  if (aceptada)
    return (
      <PantallaAcceso rol="admin" titulo="Colegio aceptado" subtitulo={aceptada.institucion} volver={null}>
        <div className="flex flex-col gap-4">
          <CircleCheck className="mx-auto size-14 text-exito" aria-hidden />
          <p role="status">
            {aceptada.enviado
              ? `Enviamos el enlace de acceso a ${aceptada.correo}. También puedes compartirlo tú.`
              : `No se pudo enviar el correo a ${aceptada.correo}. Compártele tú este enlace.`}{' '}
            Con él crea su contraseña de administrador. Vence en 24 horas y sirve una sola vez.
          </p>
          <Campo etiqueta="Enlace de acceso" value={aceptada.enlace} readOnly onFocus={(e) => e.target.select()} />
          <Button
            variante="secundario"
            onClick={() => navigator.clipboard.writeText(aceptada.enlace).then(() => setCopiado(true))}
          >
            <Copy className="size-4" aria-hidden /> {copiado ? 'Copiado' : 'Copiar enlace'}
          </Button>
        </div>
      </PantallaAcceso>
    )
  return (
    <PantallaAcceso rol="admin" titulo="Aceptar un colegio">
      <div className="flex flex-col gap-4">
        {aviso && <AvisoFormulario>{aviso}</AvisoFormulario>}
        {!solicitud && !aviso && <Cargando texto="Buscando la solicitud…" />}
        {solicitud && (
          <>
            <dl>
              <Dato etiqueta="Institución">{solicitud.institucion}</Dato>
              <Dato etiqueta="Administrador">{solicitud.administrador}</Dato>
              <Dato etiqueta="Correo (será su usuario)">{solicitud.correo}</Dato>
              <Dato etiqueta="Plan">{solicitud.plan}</Dato>
            </dl>
            <Button tamano="grande" onClick={aceptar} disabled={ocupado}>
              {ocupado ? 'Aceptando…' : 'Aceptar colegio'}
            </Button>
          </>
        )}
      </div>
    </PantallaAcceso>
  )
}
