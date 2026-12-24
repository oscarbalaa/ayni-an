import { useEffect, useState, type ReactNode } from 'react'
import { LogoColegio } from '@/components/LogoColegio'
import { Button } from '@/components/ui/button'
import { Campo } from '@/components/ui/campo'
import { Cargando } from '@/components/ui/estados'
import type { ErrorApi } from '@/lib/api'
import { elegirColegio, usePortal } from '@/lib/portal'
import { colegio } from '@/lib/sesion'
import { filtros } from '@/lib/validaciones'

/** Cloud: antes de ingresar se elige el colegio con su código. En la versión web solo muestra cuál es. */
export function ConColegio({ children }: { children: ReactNode }) {
  const portal = usePortal()
  const directo = portal.modo === 'cloud' && !portal.codigo && portal.directo
  useEffect(() => {
    if (directo) elegirColegio(directo).catch(() => elegirColegio(null))
  }, [directo])
  if (directo) return <Cargando texto="Abriendo tu colegio…" />
  if (portal.modo === 'cloud' && !portal.codigo) return <PedirCodigo />
  return (
    <>
      {portal.nombre && (
        <p className="mb-6 flex items-center justify-center gap-3 font-bold" data-testid="colegio-elegido">
          <LogoColegio portal={portal} />
          <span className="min-w-0 text-left leading-tight">
            {portal.nombre}
            {portal.modo === 'cloud' && (
              <button
                type="button"
                onClick={() => elegirColegio(null)}
                className="block cursor-pointer text-sm font-semibold text-acento-texto hover:underline"
              >
                Cambiar de colegio
              </button>
            )}
          </span>
        </p>
      )}
      {children}
    </>
  )
}

function PedirCodigo() {
  const [codigo, setCodigo] = useState('')
  const [error, setError] = useState<string | undefined>()
  const [ocupado, setOcupado] = useState(false)
  return (
    <form
      noValidate
      className="mx-auto flex w-full max-w-md flex-col gap-4 rounded-2xl border border-borde bg-superficie p-6"
      onSubmit={async (e) => {
        e.preventDefault()
        if (!colegio.valido(codigo)) return setError('Escribe el código de tu colegio, por ejemplo: los-andes.')
        setOcupado(true)
        try {
          await elegirColegio(codigo)
        } catch (x) {
          setError((x as ErrorApi).message)
          setOcupado(false)
        }
      }}
    >
      <Campo
        etiqueta="Código de tu colegio"
        value={codigo}
        onChange={(e) => {
          setCodigo(e.target.value)
          setError(undefined)
        }}
        filtro={filtros.codigoColegio}
        maxLength={40}
        autoCapitalize="off"
        spellCheck={false}
        placeholder="los-andes"
        ayuda="Te lo entrega la administración de tu colegio."
        error={error}
      />
      <Button type="submit" tamano="grande" disabled={ocupado}>
        {ocupado ? 'Buscando…' : 'Continuar'}
      </Button>
    </form>
  )
}
