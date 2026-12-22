import { ChevronDown, Mail, Phone } from 'lucide-react'
import { Link } from 'react-router'
import { Card, CardTitulo } from '@/components/ui/card'
import { usePortal } from '@/lib/portal'
import { ROLES, type Rol } from '@/layout/roles'

type Tema = { titulo: string; pasos: string[]; ruta?: string }

const COMUN: Tema[] = [
  {
    titulo: 'Cambiar mi contraseña',
    pasos: ['Abre tu nombre, arriba a la derecha.', 'Elige «Mi perfil».', 'Escribe la contraseña actual y la nueva.'],
    ruta: 'perfil',
  },
]

const ALERTAS: Tema = {
  titulo: 'Atender una alerta de riesgo',
  pasos: [
    'Abre «Alertas» y entra al estudiante.',
    'Lee qué señales aumentan (rojo) o reducen (verde) el riesgo estimado.',
    'Registra una intervención, pásala a seguimiento o descártala con su motivo.',
    'La estimación orienta: la decisión siempre es tuya.',
  ],
  ruta: 'alertas',
}

const TEMAS: Record<Rol, Tema[]> = {
  estudiante: [
    {
      titulo: 'Entregar una tarea',
      pasos: [
        'Abre «Actividades».',
        'Elige la tarea y sube tu archivo PDF.',
        'Pulsa «Entregar» antes de la fecha límite.',
      ],
      ruta: 'actividades',
    },
    {
      titulo: 'Ver mis notas y mi asistencia',
      pasos: ['En «Mis notas» están los promedios por curso y bimestre.', 'En «Mi asistencia» ves cada clase.'],
      ruta: 'notas',
    },
  ],
  docente: [
    {
      titulo: 'Registrar la asistencia',
      pasos: ['Abre «Asistencia» y elige la clase.', 'Marca a cada estudiante.', 'Pulsa «Guardar».'],
      ruta: 'asistencia',
    },
    {
      titulo: 'Crear una evaluación y calificar',
      pasos: [
        'Abre «Evaluaciones» y crea la evaluación con su puntaje máximo.',
        'Elige «Simulacro» como tipo si tiene su propia escala.',
        'En «Notas» escribe cada puntaje: AYNI calcula la nota vigesimal.',
      ],
      ruta: 'evaluaciones',
    },
    {
      titulo: 'Registrar una llamada a Dirección',
      pasos: [
        'Abre «Incidencias».',
        'Entra a «Llamadas a Dirección».',
        'Busca al estudiante, describe el motivo y guarda.',
      ],
      ruta: 'incidencias?vista=direccion',
    },
    ALERTAS,
  ],
  admin: [
    {
      titulo: 'Preparar un año escolar',
      pasos: [
        'En «Estructura académica» crea el periodo y sus bimestres.',
        'Crea las aulas y las asignaturas.',
        'Asigna los docentes y los horarios en la carga académica.',
      ],
      ruta: 'estructura',
    },
    {
      titulo: 'Matricular o importar estudiantes',
      pasos: [
        'Abre «Estudiantes».',
        'Registra uno por uno o sube el archivo de la pestaña «Importar».',
        'Revisa el resumen y confirma.',
      ],
      ruta: 'estudiantes',
    },
    {
      titulo: 'Personalizar el portal',
      pasos: ['Abre «Configuración institucional».', 'Sube el logo y completa los datos.', 'Elige el idioma y guarda.'],
      ruta: 'configuracion',
    },
    ALERTAS,
  ],
}

export default function Ayuda({ rol }: { rol: Rol }) {
  const portal = usePortal()
  const base = ROLES[rol].base
  return (
    <div className="mx-auto flex max-w-4xl flex-col gap-6">
      <header>
        <h1 className="text-3xl font-black sm:text-4xl">Ayuda y manual</h1>
        <p className="mt-1 text-lg text-texto-suave">Lo que más se usa, paso a paso.</p>
      </header>
      {[...TEMAS[rol], ...COMUN].map((t, i) => (
        <Card key={t.titulo} className="p-0 sm:p-0">
          <details open={i === 0} className="group">
            <summary className="flex cursor-pointer items-center justify-between gap-3 p-5 text-lg font-extrabold">
              {t.titulo}
              <ChevronDown className="size-5 shrink-0 transition-transform group-open:rotate-180" aria-hidden />
            </summary>
            <div className="px-5 pb-5">
              <ol className="list-decimal space-y-1 pl-5">
                {t.pasos.map((p) => (
                  <li key={p}>{p}</li>
                ))}
              </ol>
              {t.ruta && (
                <Link to={`${base}/${t.ruta}`} className="mt-3 inline-block font-bold text-accion hover:underline">
                  Ir a la pantalla
                </Link>
              )}
            </div>
          </details>
        </Card>
      ))}
      <Card>
        <CardTitulo>¿Necesitas más ayuda?</CardTitulo>
        <p className="mt-1 text-texto-suave">Escribe a la administración de {portal.nombre ?? 'tu colegio'}.</p>
        <ul className="mt-3 flex flex-wrap gap-x-6 gap-y-2">
          {portal.correo && (
            <li className="flex items-center gap-2">
              <Mail className="size-5 text-primario" aria-hidden /> {portal.correo}
            </li>
          )}
          {portal.telefono && (
            <li className="flex items-center gap-2">
              <Phone className="size-5 text-primario" aria-hidden /> {portal.telefono}
            </li>
          )}
        </ul>
        {rol === 'admin' && portal.modo === 'cloud' && (
          <Link to="/contacto?tipo=soporte" className="mt-3 inline-block font-bold text-accion hover:underline">
            Contactar al soporte de AYNI
          </Link>
        )}
      </Card>
    </div>
  )
}
