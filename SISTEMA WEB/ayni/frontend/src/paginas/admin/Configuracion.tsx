import { zodResolver } from '@hookform/resolvers/zod'
import { useMutation, useQueryClient } from '@tanstack/react-query'
import { Building2, Check, Info, Trash2, Upload } from 'lucide-react'
import { useId, useRef } from 'react'
import { useForm, useWatch } from 'react-hook-form'
import { LogoColegio } from '@/components/LogoColegio'
import { useAvisos } from '@/components/ui/avisos-contexto'
import { Button } from '@/components/ui/button'
import { Campo } from '@/components/ui/campo'
import { Card } from '@/components/ui/card'
import { EstadoVacio, Esqueleto } from '@/components/ui/estados'
import { Insignia } from '@/components/ui/insignia'
import { Miga } from '@/components/ui/miga'
import { Selector } from '@/components/ui/selector'
import { pedir, subir, type ErrorApi } from '@/lib/api'
import { useInstitucion } from '@/lib/estructura'
import { marcarErrores } from '@/lib/formularios'
import { traducir } from '@/lib/idioma'
import { cargarPortal, usePortal } from '@/lib/portal'
import { esquemaIdentidad, type DatosIdentidad } from '@/lib/validaciones'

const LOGO_MAX = 2 * 1024 * 1024
const IDIOMAS = [
  { valor: 'es', texto: 'Español (Perú)' },
  { valor: 'en', texto: 'English' },
  { valor: 'qu', texto: 'Runasimi (quechua, versión preliminar)' },
]

// Configuración institucional (pantallas 04 en Cloud y 08 en la versión web)
export default function Configuracion() {
  const { modo } = usePortal()
  const { data, isPending, isError, refetch } = useInstitucion()
  return (
    <div className="mx-auto flex max-w-7xl flex-col gap-6">
      <header>
        <Miga pasos={['Administración', 'Institución']} />
        <div className="flex flex-wrap items-center gap-3">
          <h1 className="text-3xl font-black sm:text-4xl">Configuración institucional</h1>
          <Insignia tono={modo === 'cloud' ? 'info' : 'neutro'}>
            {modo === 'cloud' ? 'Cloud' : 'Web tradicional'}
          </Insignia>
        </div>
        <p className="mt-1 text-lg text-texto-suave">Edita los datos que verá tu comunidad al iniciar sesión.</p>
      </header>
      {isPending ? (
        <Esqueleto className="h-96" />
      ) : isError ? (
        <EstadoVacio
          titulo="No se pudieron cargar los datos"
          accion={<Button onClick={() => refetch()}>Reintentar</Button>}
        />
      ) : (
        <Formulario datos={data.institucion as unknown as Record<string, string | null>} />
      )}
    </div>
  )
}

function Formulario({ datos }: { datos: Record<string, string | null> }) {
  const portal = usePortal()
  const cliente = useQueryClient()
  const avisos = useAvisos()
  const idMision = useId()
  const archivo = useRef<HTMLInputElement>(null)
  const inicial = {
    nombre: datos.nombre ?? '',
    direccion: datos.direccion ?? '',
    telefono: datos.telefono ?? '',
    correo: datos.correo ?? '',
    mision: datos.mision ?? '',
    idioma: (datos.idioma ?? 'es') as DatosIdentidad['idioma'],
  }
  const {
    register,
    handleSubmit,
    setError,
    reset,
    control,
    formState: { errors, isSubmitting, isDirty },
  } = useForm<DatosIdentidad>({ resolver: zodResolver(esquemaIdentidad), defaultValues: inicial })
  const v = useWatch({ control }) as DatosIdentidad

  const actualizar = async () => {
    await cliente.invalidateQueries({ queryKey: ['estructura', 'institucion'] })
    await cargarPortal()
  }
  const logo = useMutation({
    mutationFn: (imagen: File | null) => {
      if (!imagen) return pedir<{ mensaje: string }>('/admin/institucion/logo', { method: 'DELETE' })
      const f = new FormData()
      f.append('logo', imagen)
      return subir<{ mensaje: string }>('/admin/institucion/logo', f)
    },
    onSuccess: async (r) => {
      await actualizar()
      avisos.exito(r.mensaje)
    },
    onError: (e) => avisos.error((e as ErrorApi).errores?.logo?.[0] ?? (e as ErrorApi).message),
  })
  const elegir = (imagen?: File) => {
    if (!imagen) return
    if (!['image/png', 'image/jpeg', 'image/webp'].includes(imagen.type))
      return avisos.error('Sube el logo en PNG, JPG o WebP.')
    if (imagen.size > LOGO_MAX) return avisos.error('El logo pesa más de 2 MB.')
    logo.mutate(imagen)
  }

  const guardar = handleSubmit(async (d) => {
    const cuerpo = Object.fromEntries(Object.entries(d).map(([k, x]) => [k, x === '' ? null : x]))
    try {
      const r = await pedir<{ mensaje: string }>('/admin/institucion/identidad', {
        method: 'PUT',
        body: JSON.stringify(cuerpo),
      })
      await actualizar()
      reset(d)
      avisos.exito(r.mensaje)
    } catch (e) {
      const general = marcarErrores(e, setError, Object.keys(d))
      if (general) avisos.error(general)
    }
  })

  const t = (texto: string) => traducir(texto, v.idioma)
  return (
    <div className="grid items-start gap-6 lg:grid-cols-[minmax(0,1.45fr)_minmax(0,1fr)]">
      <Card>
        <form onSubmit={guardar} noValidate className="flex flex-col gap-4">
          <div className="flex items-center gap-3">
            <span className="grid size-11 shrink-0 place-items-center rounded-xl bg-primario-suave text-accion">
              <Building2 className="size-6" aria-hidden />
            </span>
            <div>
              <h2 className="text-xl font-extrabold">Identidad de la institución</h2>
              <p className="text-sm text-texto-suave">Datos generales y preferencias del portal</p>
            </div>
          </div>
          <div className="flex flex-wrap items-center gap-4 rounded-xl border border-dashed border-primario/40 bg-primario-suave/30 p-3.5">
            <LogoColegio portal={portal} className="size-13 text-base" />
            <div className="min-w-0 flex-1">
              <p className="font-bold">Logo institucional</p>
              <p className="text-sm text-texto-suave">PNG, JPG, WebP · máx. 2 MB</p>
            </div>
            <input
              ref={archivo}
              type="file"
              accept="image/png,image/jpeg,image/webp"
              className="sr-only"
              aria-label="Archivo del logo"
              tabIndex={-1}
              onChange={(e) => {
                elegir(e.target.files?.[0])
                e.target.value = ''
              }}
            />
            {portal.logo !== null && (
              <Button variante="fantasma" onClick={() => logo.mutate(null)} disabled={logo.isPending}>
                <Trash2 className="size-4" aria-hidden /> Quitar
              </Button>
            )}
            <Button variante="secundario" onClick={() => archivo.current?.click()} disabled={logo.isPending}>
              <Upload className="size-4" aria-hidden /> {logo.isPending ? 'Guardando…' : 'Subir imagen'}
            </Button>
          </div>
          <Campo
            etiqueta="Nombre de la institución"
            maxLength={150}
            error={errors.nombre?.message}
            {...register('nombre')}
          />
          <Campo etiqueta="Dirección" maxLength={200} error={errors.direccion?.message} {...register('direccion')} />
          <div className="grid gap-4 sm:grid-cols-2">
            <Campo
              etiqueta="Teléfono institucional"
              placeholder="Añadir teléfono"
              inputMode="numeric"
              maxLength={9}
              filtro={(x) => x.replace(/\D/g, '')}
              error={errors.telefono?.message}
              {...register('telefono')}
            />
            <Campo
              etiqueta="Correo institucional"
              placeholder="Añadir correo"
              type="email"
              maxLength={120}
              error={errors.correo?.message}
              {...register('correo')}
            />
          </div>
          <div className="flex flex-col gap-1.5">
            <label htmlFor={idMision} className="font-bold">
              Misión
            </label>
            <textarea
              id={idMision}
              rows={3}
              maxLength={600}
              aria-invalid={errors.mision ? true : undefined}
              className="w-full rounded-xl border border-borde bg-superficie px-4 py-3 outline-none focus:border-accion focus:ring-3 focus:ring-primario/20 aria-invalid:border-peligro"
              {...register('mision')}
            />
            {errors.mision && (
              <p role="alert" className="text-sm font-semibold text-peligro">
                {errors.mision.message}
              </p>
            )}
          </div>
          <Selector etiqueta="Idioma del portal" opciones={IDIOMAS} {...register('idioma')} />
          <div className="flex flex-col-reverse gap-2 sm:flex-row sm:justify-end">
            <Button variante="secundario" onClick={() => reset(inicial)} disabled={!isDirty}>
              Descartar cambios
            </Button>
            <Button type="submit" disabled={isSubmitting || !isDirty}>
              <Check className="size-4" aria-hidden /> {isSubmitting ? 'Guardando…' : 'Guardar cambios'}
            </Button>
          </div>
        </form>
      </Card>

      <div className="flex flex-col gap-4">
        <Card className="overflow-hidden p-0 sm:p-0" aria-labelledby="titulo-vista">
          <div className="p-5">
            <h2 id="titulo-vista" className="text-xl font-extrabold">
              Vista previa del portal
            </h2>
            <p className="text-sm text-texto-suave">Así lo verá tu comunidad al iniciar sesión.</p>
          </div>
          <div className="flex items-center gap-3 border-y border-durazno/40 bg-marfil p-5">
            <LogoColegio portal={{ ...portal, nombre: v.nombre }} className="size-12 bg-white text-base" />
            <div className="min-w-0">
              <p className="font-extrabold break-words">{v.nombre || 'Tu colegio'}</p>
              <p className="text-sm text-texto-suave">Portal institucional</p>
            </div>
          </div>
          <div className="p-5">
            <h3 className="font-extrabold">{t('Misión')}</h3>
            <p className="mt-1 break-words text-texto-suave">{v.mision || '—'}</p>
            <dl className="mt-4 grid grid-cols-[auto_minmax(0,1fr)] gap-x-4 gap-y-2 border-t border-borde pt-3">
              {(
                [
                  ['Dirección', v.direccion],
                  ['Teléfono', v.telefono],
                  ['Correo', v.correo],
                ] as const
              ).map(([etiqueta, valor]) => (
                <div key={etiqueta} className="contents">
                  <dt className="font-bold">{t(etiqueta)}</dt>
                  <dd className="break-words text-texto-suave">{valor || '—'}</dd>
                </div>
              ))}
            </dl>
            {v.idioma !== 'es' && (
              <p className="mt-4 text-sm text-texto-suave">
                Se traducen el menú, la portada y el ingreso. Las pantallas de gestión siguen en español.
              </p>
            )}
          </div>
        </Card>
        <p className="flex items-center gap-2 rounded-xl bg-exito/10 px-4 py-3 text-exito">
          <Info className="size-5 shrink-0" aria-hidden /> Los cambios se aplican a esta institución.
        </p>
      </div>
    </div>
  )
}
