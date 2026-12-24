import type { ReactNode } from 'react'
import { Button } from '@/components/ui/button'
import { Cargando, EstadoVacio } from '@/components/ui/estados'
import { usePortal } from '@/lib/portal'
import PaginaError from '../errores/PaginaError'

/** La versión web no tiene planes, compras ni registro */
export function SoloCloud({ children }: { children: ReactNode }) {
  const { modo, listo, fallo } = usePortal()
  if (modo === 'cloud') return children
  if (!listo) return <Cargando />
  if (fallo)
    return (
      <EstadoVacio
        titulo="No pudimos conectar con el servidor"
        descripcion="Espera un momento y vuelve a intentarlo."
        accion={<Button onClick={() => window.location.reload()}>Reintentar</Button>}
      />
    )
  return <PaginaError codigo={404} />
}
