import type { ReactNode } from 'react'
import { usePortal } from '@/lib/portal'
import PaginaError from '../errores/PaginaError'

/** La versión web no tiene planes, compras ni registro */
export function SoloCloud({ children }: { children: ReactNode }) {
  const { modo, listo } = usePortal()
  if (modo === 'cloud') return children
  return listo ? <PaginaError codigo={404} /> : null
}
