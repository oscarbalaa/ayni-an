import { usePortal, type Idioma } from './portal'

// Traducciones del portal: la clave es el texto en español. Lo que no está aquí se muestra en español.
// El quechua (chanka/collao, vocabulario escolar básico) debe revisarlo un hablante antes de usarse en un colegio.
const TEXTOS: Record<string, [en: string, qu: string]> = {
  Inicio: ['Home', 'Qallariy'],
  'Panel de riesgo': ['Risk dashboard', 'Sasachakuy qhaway'],
  Alertas: ['Alerts', 'Willakuykuna'],
  Estudiantes: ['Students', 'Yachaqkuna'],
  'Mis estudiantes': ['My students', 'Yachaqniykuna'],
  Docentes: ['Teachers', 'Yachachiqkuna'],
  Asistencia: ['Attendance', 'Hamusqankuna'],
  'Mi asistencia': ['My attendance', 'Hamusqay'],
  Usuarios: ['Users', 'Runakuna'],
  'Estructura académica': ['Academic structure', 'Yachay wasi kamachiy'],
  Incidencias: ['Incidents', 'Imapas pasasqan'],
  Reportes: ['Reports', 'Willanakuna'],
  Evaluaciones: ['Assessments', 'Chaninchaykuna'],
  Notas: ['Grades', 'Chaninkuna'],
  'Mis notas': ['My grades', 'Chaniykuna'],
  Calificaciones: ['Final grades', 'Tukuy chaninkuna'],
  Coordinación: ['Coordination', 'Umalliq'],
  'Mi horario': ['My timetable', 'Pachay'],
  Actividades: ['Activities', 'Ruwanakuna'],
  Notificaciones: ['Notifications', 'Willakuykuna'],
  'Configuración institucional': ['School settings', 'Yachay wasip allichaynin'],
  'Planes y suscripción': ['Plans and subscription', 'Planes nisqakuna'],
  'Ayuda y manual': ['Help and manual', 'Yanapakuy'],
  'Mi perfil': ['My profile', 'Ñuqamanta'],
  'Cerrar sesión': ['Sign out', 'Lluqsiy'],
  Estudiante: ['Student', 'Yachaq'],
  Docente: ['Teacher', 'Yachachiq'],
  Administrativo: ['Administration', 'Kamachiq'],
  Administración: ['Administration', 'Kamachiq'],
  Periodo: ['School year', 'Wata'],
  'Buenos días': ['Good morning', 'Allin punchaw'],
  'Buenas tardes': ['Good afternoon', 'Allin chisi'],
  'Buenas noches': ['Good evening', 'Allin tuta'],
  'Descubre Ayni': ['Discover Ayni', 'Aynita riqsiy'],
  Beneficios: ['Benefits', 'Allinninkuna'],
  Planes: ['Plans', 'Planes'],
  'Piki y Tambo': ['Piki and Tambo', 'Piki Tambuwan'],
  Contacto: ['Contact', 'Rimanakuy'],
  Ingresar: ['Sign in', 'Yaykuy'],
  'Señales claras': ['Clear signals', 'Sut’i willakuykuna'],
  'para acompañar mejor': ['for better support', 'allin yanapanapaq'],
  Misión: ['Mission', 'Munayninchik'],
  Dirección: ['Address', 'Maypi kasqan'],
  Teléfono: ['Phone', 'Telefono'],
  Correo: ['Email', 'Correo'],
  '¿Cómo deseas ingresar?': ['How do you want to sign in?', '¿Imaynatataq yaykuyta munanki?'],
  Soy: ['I am a', 'Ñuqaqa'],
  estudiante: ['student', 'yachaq kani'],
  docente: ['teacher', 'yachachiq kani'],
  'Consulta tus actividades, notas y horario.': [
    'Check your activities, grades and timetable.',
    'Ruwanaykikunata, chaniykikunata, pachaykita qhaway.',
  ],
  'Registra avances y acompaña a tus estudiantes.': [
    'Record progress and support your students.',
    'Yachaqniykikunata yanapay.',
  ],
  'Ingresar como estudiante': ['Sign in as a student', 'Yachaq hina yaykuy'],
  'Ingresar como docente': ['Sign in as a teacher', 'Yachachiq hina yaykuy'],
  'Bienvenido de nuevo': ['Welcome back', 'Allin hamusqayki'],
  'Acceso administrativo': ['Administrative access', 'Kamachiqpa yaykunan'],
  'Ingresa a tu espacio de estudiante': ['Sign in to your student space', 'Yachaqpa kitinman yaykuy'],
  'Ingresa a tu espacio docente': ['Sign in to your teacher space', 'Yachachiqpa kitinman yaykuy'],
  'Ingresa para gestionar la plataforma': ['Sign in to manage the platform', 'Kamachinaykipaq yaykuy'],
  'Código de estudiante': ['Student code', 'Yachaqpa codigon'],
  Usuario: ['Username', 'Sutiyki'],
  Contraseña: ['Password', 'Pakasqa rimay'],
  Recordarme: ['Remember me', 'Yuyaway'],
  '¿Olvidaste tu contraseña?': ['Forgot your password?', '¿Pakasqa rimaynikita qunqarqankichu?'],
  'Volver al inicio': ['Back to home', 'Qallariyman kutiy'],
}

export function traducir(texto: string, idioma: Idioma): string {
  if (idioma === 'es') return texto
  return TEXTOS[texto]?.[idioma === 'en' ? 0 : 1] ?? texto
}

/** const t = useT(); t('Inicio') */
export function useT() {
  const { idioma } = usePortal()
  return (texto: string) => traducir(texto, idioma)
}
