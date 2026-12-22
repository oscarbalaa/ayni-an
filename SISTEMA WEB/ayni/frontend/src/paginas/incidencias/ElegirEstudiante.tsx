import { Search } from 'lucide-react'
import { useEffect, useId, useState } from 'react'
import { Button } from '@/components/ui/button'
import { useEstudiantesIncidencia, type EstudianteIncidencia, type RolIncidencias } from '@/lib/incidencias'

/** Busca entre los estudiantes con matrícula activa que el usuario puede ver */
export function ElegirEstudiante({
  rol,
  elegido,
  onElegir,
  error,
}: {
  rol: RolIncidencias
  elegido: EstudianteIncidencia | null
  onElegir: (e: EstudianteIncidencia | null) => void
  error?: string
}) {
  const id = useId()
  const [texto, setTexto] = useState('')
  const [buscar, setBuscar] = useState('')
  useEffect(() => {
    const espera = window.setTimeout(() => setBuscar(texto.trim()), 300)
    return () => window.clearTimeout(espera)
  }, [texto])
  const { data, isFetching } = useEstudiantesIncidencia(rol, buscar)

  if (elegido)
    return (
      <div className="flex flex-col gap-1.5">
        <span className="font-bold">Estudiante</span>
        <div className="flex items-center justify-between gap-2 rounded-xl border border-accion/40 bg-primario-suave/40 px-4 py-2.5">
          <span className="min-w-0 leading-tight">
            <span className="block truncate font-bold" data-testid="estudiante-elegido">
              {elegido.nombre}
            </span>
            <span className="text-sm text-texto-suave">
              {elegido.codigo} · {elegido.aula}
            </span>
          </span>
          <Button variante="fantasma" tamano="chico" onClick={() => onElegir(null)}>
            Cambiar
          </Button>
        </div>
      </div>
    )

  const lista = data?.estudiantes ?? []
  return (
    <div className="flex flex-col gap-1.5">
      <label htmlFor={id} className="font-bold">
        Estudiante
      </label>
      <div className="relative">
        <Search
          className="pointer-events-none absolute top-1/2 left-3 size-5 -translate-y-1/2 text-texto-suave"
          aria-hidden
        />
        <input
          id={id}
          type="search"
          value={texto}
          maxLength={100}
          placeholder="Buscar por nombre o código…"
          aria-invalid={error ? true : undefined}
          aria-describedby={error ? `${id}-error` : undefined}
          onChange={(e) => setTexto(e.target.value)}
          className="h-11 w-full rounded-xl border border-borde bg-superficie pr-3 pl-10 outline-none focus:border-accion focus:ring-3 focus:ring-primario/20 aria-invalid:border-peligro"
        />
      </div>
      {error && (
        <p id={`${id}-error`} role="alert" className="text-sm font-semibold text-peligro">
          {error}
        </p>
      )}
      <ul
        className="max-h-56 overflow-y-auto rounded-xl border border-borde"
        aria-label="Estudiantes encontrados"
        aria-busy={isFetching}
      >
        {lista.length === 0 ? (
          <li className="px-4 py-3 text-texto-suave">
            {data ? 'Ningún estudiante coincide.' : 'Buscando estudiantes…'}
          </li>
        ) : (
          lista.map((e) => (
            <li key={e.matricula_id} className="border-b border-borde last:border-b-0">
              <button
                type="button"
                onClick={() => onElegir(e)}
                className="flex w-full cursor-pointer items-center justify-between gap-2 px-4 py-2 text-left hover:bg-fondo"
                aria-label={`Elegir a ${e.nombre}`}
              >
                <span className="min-w-0 truncate font-semibold">{e.nombre}</span>
                <span className="shrink-0 text-sm text-texto-suave">{e.aula}</span>
              </button>
            </li>
          ))
        )}
      </ul>
    </div>
  )
}
