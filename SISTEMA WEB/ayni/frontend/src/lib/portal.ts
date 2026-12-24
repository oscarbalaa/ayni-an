import { useSyncExternalStore } from 'react'
import { ErrorApi, pedir, URL_API } from './api'
import { colegio } from './sesion'

export type Idioma = 'es' | 'en' | 'qu'

/** Lo que se sabe del colegio antes de ingresar (GET /institucion) */
export type Portal = {
  modo: 'web' | 'cloud'
  codigo: string | null
  nombre: string | null
  direccion: string | null
  telefono: string | null
  correo: string | null
  mision: string | null
  idioma: Idioma
  logo: number | null
  /** Cloud: colegio al que se entra sin escribir su código */
  directo?: string | null
  /** El servidor no respondió: no se sabe si es web o Cloud */
  fallo?: boolean
  /** false hasta que responde el servidor */
  listo: boolean
}

const VACIO: Portal = {
  modo: 'web',
  codigo: null,
  nombre: null,
  direccion: null,
  telefono: null,
  correo: null,
  mision: null,
  idioma: 'es',
  logo: null,
  listo: false,
}

let actual = VACIO
const oyentes = new Set<() => void>()

export function fijarPortal(portal: Partial<Portal>) {
  actual = { ...VACIO, ...portal, listo: true }
  document.documentElement.lang = actual.idioma
  document.title = actual.nombre ? `${actual.nombre} · AYNI` : 'AYNI'
  oyentes.forEach((avisar) => avisar())
}

/** Pide los datos del colegio. En Cloud, sin código elegido, solo se sabe que hay planes. */
export async function cargarPortal(intentos = 3): Promise<Portal> {
  try {
    fijarPortal(await pedir<Portal>('/institucion'))
  } catch (e) {
    const error = e as ErrorApi
    if (error.datos?.espacio_eliminado) {
      colegio.guardar(null)
      const p = new URLSearchParams({ ultimo_dia: String(error.datos.ultimo_dia_en ?? '') })
      window.location.replace(`${import.meta.env.BASE_URL}espacio-eliminado?${p}`)
    } else if (error.estado === 404 && colegio.leer()) {
      // El código guardado ya no existe: se vuelve a preguntar
      colegio.guardar(null)
      return cargarPortal()
    } else if (intentos > 1 && !(error.estado >= 400 && error.estado < 500)) {
      // Un corte pasajero del servidor no debe parecer una página que no existe
      await new Promise((seguir) => setTimeout(seguir, 1500))
      return cargarPortal(intentos - 1)
    } else fijarPortal({ ...actual, fallo: true })
  }
  return actual
}

/** Cambia de colegio (Cloud). Lanza ErrorApi si el código no existe. */
export async function elegirColegio(codigo: string | null) {
  if (codigo === null) {
    colegio.guardar(null)
    fijarPortal({ modo: 'cloud' })
    return
  }
  const portal = await pedir<Portal>('/institucion', { headers: { 'X-Colegio': codigo } })
  colegio.guardar(codigo)
  fijarPortal(portal)
}

export const usePortal = () =>
  useSyncExternalStore(
    (avisar) => {
      oyentes.add(avisar)
      return () => oyentes.delete(avisar)
    },
    () => actual,
  )

/** Una imagen no puede enviar cabeceras: el código del colegio va en la dirección */
export const urlLogo = (p: Pick<Portal, 'codigo' | 'logo'>) =>
  p.logo === null ? null : `${URL_API}/institucion/logo?v=${p.logo}${p.codigo ? `&colegio=${p.codigo}` : ''}`

/** "I. E. P. El Señor es mi Pastor" → "ES" */
export const siglas = (nombre: string) =>
  nombre
    .replace(/^(I\W*E\W*P?\b\W*|Institución Educativa|Colegio)\s*/i, '')
    .split(/\s+/)
    .slice(0, 2)
    .map((p) => p[0] ?? '')
    .join('')
    .toUpperCase()
