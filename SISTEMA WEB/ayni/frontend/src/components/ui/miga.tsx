import { ChevronRight } from 'lucide-react'

/** "Administración › Institución": ubica la pantalla dentro del menú */
export function Miga({ pasos }: { pasos: string[] }) {
  return (
    <p className="mb-1 flex flex-wrap items-center gap-2 text-sm text-texto-suave">
      {pasos.map((p, i) => (
        <span key={p} className="flex items-center gap-2">
          {i > 0 && <ChevronRight className="size-4" aria-hidden />}
          {p}
        </span>
      ))}
    </p>
  )
}
