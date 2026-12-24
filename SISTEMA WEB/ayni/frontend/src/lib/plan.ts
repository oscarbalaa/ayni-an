import { useQuery } from '@tanstack/react-query'
import { pedir } from './api'

export type CodigoPlan = 'gratis' | 'esencial' | 'academico' | 'institucional'

export type Plan = {
  codigo: CodigoPlan
  nombre: string
  publico: string
  precio: number | string
  estudiantes: number
  aulas: number | null
  gb: number | string
  predicciones: number
  acompanamiento: string
}

export type Suscripcion = {
  codigo: string
  nombre: string
  correo: string
  estado: 'ACTIVO' | 'VENCIDO' | 'ELIMINADO'
  vence_en: string | null
  ultimo_dia_en: string | null
  eliminacion_en: string | null
  plan: Omit<Plan, 'codigo' | 'nombre' | 'publico'> & { plan: CodigoPlan; plan_nombre: string }
}

export type MiPlan = {
  suscripcion: Suscripcion
  uso: { estudiantes: number; aulas: number; bytes: number; predicciones: number }
  planes: Plan[]
}

export type Compra = {
  clave: string
  pedido: string
  plan: CodigoPlan
  plan_nombre: string
  institucion: string
  administrador: string
  correo: string
  comprobante: 'BOLETA' | 'FACTURA'
  importe: number | string
  estado: 'CREADA' | 'PENDIENTE' | 'RECHAZADA' | 'PAGADA'
  vigencia_desde: string | null
  vigencia_hasta: string | null
  renovacion: boolean
  /** El colegio nuevo espera que lo acepten */
  por_aprobar?: boolean
}

export const usePlanes = () =>
  useQuery({
    queryKey: ['planes'],
    queryFn: async () => (await pedir<{ planes: Plan[] }>('/nube/planes')).planes,
    staleTime: 600_000,
  })

export const useMiPlan = (activo = true) =>
  useQuery({ queryKey: ['mi-plan'], queryFn: () => pedir<MiPlan>('/admin/plan'), enabled: activo })

export const useCompra = (clave: string) =>
  useQuery({ queryKey: ['compra', clave], queryFn: () => pedir<Compra>(`/nube/compras/${clave}`), gcTime: 0 })

/** 1200 → "1 200" */
export const miles = (n: number | string) => Number(n).toLocaleString('es-PE').replace(/,/g, '\u00a0')

/** 449 → "S/ 449,00" */
export const soles = (n: number | string) => `S/\u00a0${Number(n).toFixed(2).replace('.', ',')}`

const FECHA = new Intl.DateTimeFormat('es-PE', {
  day: 'numeric',
  month: 'long',
  year: 'numeric',
  timeZone: 'America/Lima',
})
const HORA = new Intl.DateTimeFormat('es-PE', {
  hour: 'numeric',
  minute: '2-digit',
  hour12: true,
  timeZone: 'America/Lima',
})

export const dia = (iso: string) => FECHA.format(new Date(iso))
/** "31 de enero de 2027 · 11:59 p. m." */
export const diaHora = (iso: string) => `${dia(iso)} · ${HORA.format(new Date(iso))}`

export const incluye = (p: Pick<Plan, 'estudiantes' | 'gb' | 'predicciones' | 'acompanamiento'>) => [
  `Hasta ${miles(p.estudiantes)} estudiantes activos`,
  `${Number(p.gb)} GB de archivos`,
  `${miles(p.predicciones)} predicciones de IA al mes`,
  p.acompanamiento,
]
