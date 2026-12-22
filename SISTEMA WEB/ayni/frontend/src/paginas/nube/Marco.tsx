import { ArrowLeft, Check, Lock } from 'lucide-react'
import type { ReactNode } from 'react'
import { Link } from 'react-router'
import logoAdmin from '@/assets/logo-admin.svg'
import { ProveedorDatos } from '@/lib/datos'
import { cn } from '@/lib/utils'

const PASOS = ['Datos de compra', 'Pago', 'Activación']

/** Páginas públicas de la versión Cloud: cabecera, pasos de la compra y título */
export function Marco({
  titulo,
  detalle,
  paso,
  volver,
  children,
}: {
  titulo: string
  detalle?: ReactNode
  /** 1 a 3; sin paso no se muestra la guía */
  paso?: number
  volver?: { a: string; texto: string }
  children: ReactNode
}) {
  return (
    <ProveedorDatos>
      <div data-tema="admin" className="min-h-screen bg-[#fbf9fc] text-texto">
        <header className="border-b border-borde bg-superficie">
          <div className="mx-auto flex h-20 max-w-6xl items-center justify-between px-4 sm:px-6">
            <Link to="/" aria-label="Ayni, inicio">
              <img src={logoAdmin} alt="Ayni" width={110} height={53} className="h-12 w-auto" />
            </Link>
            {paso && (
              <span className="flex items-center gap-2 text-texto-suave">
                <Lock className="size-4" aria-hidden /> Compra de prueba
              </span>
            )}
          </div>
        </header>
        <main className="mx-auto max-w-6xl px-4 py-8 sm:px-6">
          {paso && (
            <ol className="mb-6 flex flex-wrap items-center gap-x-3 gap-y-2" aria-label="Pasos de la compra">
              {PASOS.map((texto, i) => {
                const n = i + 1
                return (
                  <li key={texto} aria-current={n === paso ? 'step' : undefined} className="flex items-center gap-2">
                    {i > 0 && <span className="mr-1 h-px w-7 bg-borde" aria-hidden />}
                    <span
                      className={cn(
                        'grid size-7 place-items-center rounded-full text-sm font-extrabold',
                        n < paso && 'bg-exito/12 text-exito',
                        n === paso && 'bg-accion text-white',
                        n > paso && 'bg-texto/8 text-texto-suave',
                      )}
                    >
                      {n < paso ? <Check className="size-4" aria-label="Listo" /> : n}
                    </span>
                    <span className={cn('text-sm font-bold', n === paso ? 'text-accion' : 'text-texto-suave')}>
                      {texto}
                    </span>
                  </li>
                )
              })}
            </ol>
          )}
          {volver && (
            <Link to={volver.a} className="mb-3 inline-flex items-center gap-1.5 font-bold text-accion hover:underline">
              <ArrowLeft className="size-4" aria-hidden /> {volver.texto}
            </Link>
          )}
          <h1 className="text-3xl font-black sm:text-4xl">{titulo}</h1>
          {detalle && <p className="mt-1.5 text-lg text-texto-suave">{detalle}</p>}
          <div className="mt-6">{children}</div>
        </main>
      </div>
    </ProveedorDatos>
  )
}

/** Fila "etiqueta … valor" de los resúmenes */
export function Dato({ etiqueta, children }: { etiqueta: string; children: ReactNode }) {
  return (
    <div className="flex justify-between gap-4 py-1">
      <dt className="text-texto-suave">{etiqueta}</dt>
      <dd className="min-w-0 text-right font-bold break-words">{children}</dd>
    </div>
  )
}
