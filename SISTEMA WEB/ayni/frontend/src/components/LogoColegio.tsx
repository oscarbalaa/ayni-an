import { cn } from '@/lib/utils'
import { siglas, urlLogo, type Portal } from '@/lib/portal'

/** Logo del colegio o, si no subió uno, sus siglas */
export function LogoColegio({
  portal,
  className,
}: {
  portal: Pick<Portal, 'codigo' | 'logo' | 'nombre'>
  className?: string
}) {
  const url = urlLogo(portal)
  return url ? (
    <img src={url} alt="" className={cn('size-9 shrink-0 rounded-lg bg-white object-contain', className)} />
  ) : (
    <span
      aria-hidden
      className={cn(
        'grid size-9 shrink-0 place-items-center rounded-lg bg-exito/10 text-sm font-extrabold text-exito',
        className,
      )}
    >
      {siglas(portal.nombre ?? '')}
    </span>
  )
}
