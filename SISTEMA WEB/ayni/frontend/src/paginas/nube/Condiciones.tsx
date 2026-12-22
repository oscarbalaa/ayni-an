import { Card } from '@/components/ui/card'
import { Marco } from './Marco'

const PUNTOS: [string, string][] = [
  [
    'Qué es este servicio',
    'AYNI es un proyecto académico de la Universidad Nacional del Santa. Los pagos son simulados: no se cobra dinero ni se piden datos de tarjeta, y los comprobantes no tienen valor tributario.',
  ],
  [
    'Vigencia y renovación',
    'Cada plan dura 30 días y se renueva a mano. Si vence, el espacio queda en modo de solo lectura durante 40 días calendario, en los que puedes renovar o exportar tus datos. Avisamos 7 días y 1 día antes de eliminarlos.',
  ],
  [
    'Qué datos se guardan',
    'Los datos académicos que registra tu colegio y los datos de contacto del administrador. El colegio es responsable de contar con la autorización de las familias, según la Ley N.º 29733 de Protección de Datos Personales.',
  ],
  [
    'Dónde se guardan',
    'En servidores de Google Cloud y Amazon Web Services. Cada colegio tiene su propio espacio separado en la base de datos. Las contraseñas se guardan cifradas de forma irreversible.',
  ],
  [
    'Uso de la inteligencia artificial',
    'El modelo estima la probabilidad de riesgo académico con indicadores numéricos (asistencia, notas, entregas, incidencias y llamadas a Dirección). No recibe nombres ni documentos. El resultado orienta al tutor y nunca decide por él.',
  ],
  [
    'Eliminación',
    'Al terminar el plazo de conservación, el espacio y sus archivos se eliminan de forma definitiva. Las copias de respaldo se borran al cumplir su propio plazo de retención.',
  ],
]

export default function Condiciones() {
  return (
    <Marco titulo="Condiciones del plan y política de datos" volver={{ a: '/', texto: 'Volver al inicio' }}>
      <Card className="flex max-w-3xl flex-col gap-5">
        {PUNTOS.map(([titulo, texto]) => (
          <section key={titulo}>
            <h2 className="text-lg font-extrabold">{titulo}</h2>
            <p className="mt-1 text-texto-suave">{texto}</p>
          </section>
        ))}
      </Card>
    </Marco>
  )
}
