import { Trash2 } from 'lucide-react'
import { Link, useSearchParams } from 'react-router'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { dia } from '@/lib/plan'
import { Marco } from './Marco'

// Pantalla 18
export default function EspacioEliminado() {
  const [parametros] = useSearchParams()
  const ultimo = parametros.get('ultimo_dia') ?? ''
  const valido = ultimo !== '' && !Number.isNaN(Date.parse(ultimo))
  return (
    <Marco titulo="El espacio de tu colegio fue eliminado">
      <Card className="max-w-2xl">
        <span className="grid size-14 place-items-center rounded-xl bg-peligro/10 text-peligro">
          <Trash2 className="size-7" aria-hidden />
        </span>
        <p className="mt-4 text-lg">
          {valido
            ? `El plazo para renovar o exportar terminó el ${dia(ultimo)}.`
            : 'El plazo para renovar o exportar terminó.'}{' '}
          Los datos académicos y los archivos ya no se pueden recuperar.
        </p>
        <div className="mt-5 flex flex-wrap gap-2">
          <Button asChild>
            <Link to="/explorar">Crear un espacio nuevo</Link>
          </Button>
          <Button asChild variante="secundario">
            <Link to="/contacto?tipo=soporte">Contactar soporte</Link>
          </Button>
        </div>
      </Card>
    </Marco>
  )
}
