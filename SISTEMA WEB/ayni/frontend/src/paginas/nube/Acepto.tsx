import { useId, type ComponentProps } from 'react'
import { Link } from 'react-router'

/** Casilla con el enlace a las condiciones */
export function Acepto({ error, ...props }: Omit<ComponentProps<'input'>, 'type' | 'id'> & { error?: string }) {
  const id = useId()
  return (
    <div>
      <div className="flex items-start gap-3">
        <input
          id={id}
          type="checkbox"
          className="mt-0.5 size-5 shrink-0 cursor-pointer accent-accion"
          aria-invalid={error ? true : undefined}
          aria-describedby={error ? `${id}-error` : undefined}
          {...props}
        />
        <label htmlFor={id} className="cursor-pointer">
          He leído las{' '}
          <Link to="/condiciones" target="_blank" className="font-bold text-accion underline">
            condiciones del plan y la política de datos
          </Link>
          .
        </label>
      </div>
      {error && (
        <p id={`${id}-error`} role="alert" className="mt-1 text-sm font-semibold text-peligro">
          {error}
        </p>
      )}
    </div>
  )
}
