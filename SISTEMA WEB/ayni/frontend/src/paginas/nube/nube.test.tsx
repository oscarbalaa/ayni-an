import { act, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'
import { fijarPortal, siglas, urlLogo, cargarPortal, type Portal } from '@/lib/portal'
import type { Compra, MiPlan, Plan } from '@/lib/plan'
import { colegio, token } from '@/lib/sesion'
import { conSesion, cuerpoEnviado, renderizarEn, simularApi } from '@/pruebas/utilidades'

// RF-69, RF-74, RF-76 a RF-80: versión Cloud (planes, compra simulada, activación) y portal configurable

const PLANES: Plan[] = [
  ['gratis', 'Exploración gratis', 0, 40, 1, 0.5, 40],
  ['esencial', 'Esencial', 199, 120, null, 5, 600],
  ['academico', 'Académico', 449, 600, null, 20, 3000],
  ['institucional', 'Institucional', 899, 1200, null, 60, 6000],
].map(([codigo, nombre, precio, estudiantes, aulas, gb, predicciones]) => ({
  codigo,
  nombre,
  precio,
  estudiantes,
  aulas,
  gb,
  predicciones,
  publico: 'Para colegios',
  acompanamiento: 'Soporte por correo',
})) as Plan[]

const PORTAL: Partial<Portal> = {
  modo: 'cloud',
  codigo: 'los-andes',
  nombre: 'I. E. P. Los Andes',
  idioma: 'es',
  logo: null,
}

const miPlan = (extra: Partial<MiPlan['suscripcion']> = {}, uso: Partial<MiPlan['uso']> = {}): MiPlan => ({
  suscripcion: {
    codigo: 'los-andes',
    nombre: 'I. E. P. Los Andes',
    correo: 'direccion@losandes.edu.pe',
    estado: 'ACTIVO',
    vence_en: '2027-01-31T23:59:59-05:00',
    ultimo_dia_en: '2027-03-12T23:59:59-05:00',
    eliminacion_en: '2027-03-13T00:00:00-05:00',
    plan: {
      plan: 'academico',
      plan_nombre: 'Académico',
      precio: 449,
      estudiantes: 600,
      aulas: null,
      gb: 20,
      predicciones: 3000,
      acompanamiento: 'Capacitación',
    },
    ...extra,
  },
  uso: { estudiantes: 553, aulas: 18, bytes: 8.4 * 1024 ** 3, predicciones: 2212, ...uso },
  planes: PLANES,
})

function comoAdmin(ruta: string, respuestas: Parameters<typeof simularApi>[0], portal: Partial<Portal> = PORTAL) {
  fijarPortal(portal)
  const usuario = conSesion('admin')
  const fetch = simularApi({
    '/auth/yo': [200, { usuario }],
    '/calendario/actual': [200, { periodo: null, bimestre: null }],
    '/notificaciones/resumen': [200, { pendientes: 0, recientes: [] }],
    '/admin/plan': [200, miPlan()],
    ...respuestas,
  })
  renderizarEn(ruta)
  return fetch
}

beforeEach(() => {
  localStorage.clear()
  act(() => fijarPortal({ modo: 'web', listo: true }))
})

describe('portal del colegio', () => {
  it('saca las siglas sin el tipo de institución y arma la dirección del logo', () => {
    expect(siglas('I. E. P. El Señor es mi Pastor')).toBe('ES')
    expect(siglas('I.E.P. Los Andes')).toBe('LA')
    expect(siglas('Innova')).toBe('I')
    expect(urlLogo({ codigo: 'los-andes', logo: 7 })).toContain('/institucion/logo?v=7&colegio=los-andes')
    expect(urlLogo({ codigo: null, logo: null })).toBeNull()
  })

  it('al cambiar de colegio cierra la sesión del anterior', () => {
    token.guardar('abc')
    colegio.guardar('los-andes')
    expect(token.leer()).toBeNull()
  })

  it('olvida un código guardado que ya no existe', async () => {
    colegio.guardar('borrado')
    simularApi({ '/institucion': () => (colegio.leer() ? [404, { mensaje: 'x' }] : [200, { modo: 'cloud' }]) })
    await act(async () => void (await cargarPortal()))
    expect(colegio.leer()).toBeNull()
  })

  it('un corte del servidor no se muestra como página inexistente', async () => {
    let veces = 0
    simularApi({ '/institucion': () => (++veces < 2 ? [500, {}] : [200, { modo: 'cloud' }]) })
    await act(async () => void (await cargarPortal()))
    expect(veces).toBe(2)

    fijarPortal({ fallo: true })
    renderizarEn('/activar?token=' + 'a'.repeat(30))
    expect(await screen.findByRole('button', { name: 'Reintentar' })).toBeInTheDocument()
    expect(screen.queryByText('Esta página no existe')).not.toBeInTheDocument()
  })

  it('traduce el ingreso al idioma del colegio', async () => {
    fijarPortal({ ...PORTAL, idioma: 'en' })
    simularApi({})
    renderizarEn('/ingresar')
    expect(await screen.findByRole('heading', { name: 'How do you want to sign in?' })).toBeInTheDocument()
    expect(document.documentElement.lang).toBe('en')
  })
})

describe('ingreso en Cloud', () => {
  it('pide el código del colegio y luego muestra el ingreso', async () => {
    fijarPortal({ modo: 'cloud' })
    const fetch = simularApi({ '/institucion': [200, PORTAL] })
    renderizarEn('/ingresar/docente')
    await userEvent.click(await screen.findByRole('button', { name: 'Continuar' }))
    expect(screen.getByText(/Escribe el código de tu colegio/)).toBeInTheDocument()

    await userEvent.type(screen.getByLabelText('Código de tu colegio'), 'Los Andes')
    expect(screen.getByLabelText('Código de tu colegio')).toHaveValue('losandes')
    await userEvent.click(screen.getByRole('button', { name: 'Continuar' }))
    expect(await screen.findByLabelText('DNI')).toBeInTheDocument()
    expect(screen.getByTestId('colegio-elegido')).toHaveTextContent('I. E. P. Los Andes')
    expect(fetch.mock.calls.some(([, o]) => o?.headers?.['X-Colegio'] === 'losandes')).toBe(true)
  })
})

describe('colegio directo', () => {
  it('entra sin pedir el código y permite cambiar de colegio', async () => {
    fijarPortal({ modo: 'cloud', directo: 'los-andes' })
    simularApi({ '/institucion': [200, PORTAL] })
    renderizarEn('/ingresar/docente')
    expect(await screen.findByLabelText('DNI')).toBeInTheDocument()
    expect(colegio.leer()).toBe('los-andes')
    await userEvent.click(screen.getByRole('button', { name: 'Cambiar de colegio' }))
    expect(await screen.findByLabelText('Código de tu colegio')).toBeInTheDocument()
  })
})

describe('aprobación de un colegio', () => {
  it('avisa que la solicitud queda en revisión', async () => {
    fijarPortal({ modo: 'cloud' })
    simularApi({ '/nube/registros': [202, { mensaje: 'x', por_aprobar: true }] })
    renderizarEn('/explorar')
    await userEvent.type(await screen.findByLabelText('Nombre de la institución'), 'Los Andes')
    await userEvent.type(screen.getByLabelText('Nombre del administrador'), 'Carlos Medina')
    await userEvent.type(screen.getByLabelText('Correo institucional'), 'direccion@losandes.edu.pe')
    await userEvent.click(screen.getByRole('checkbox'))
    await userEvent.click(screen.getByRole('button', { name: 'Solicitar mi espacio' }))
    expect(await screen.findByRole('heading', { name: 'Recibimos tu solicitud' })).toBeInTheDocument()
  })

  it('abrir el enlace no acepta nada; al pulsar entrega el enlace del colegio', async () => {
    fijarPortal({ modo: 'cloud' })
    const enlace = 'http://localhost/activar?token=abc'
    const fetch = simularApi({
      'POST /nube/aprobaciones/ver': [
        200,
        { institucion: 'Los Andes', administrador: 'Carlos', correo: 'a@losandes.edu.pe', plan: 'Académico' },
      ],
      'POST /nube/aprobaciones': [
        200,
        { institucion: 'Los Andes', correo: 'a@losandes.edu.pe', enviado: false, enlace },
      ],
    })
    renderizarEn(`/aprobar?token=${'t'.repeat(40)}`)
    const boton = await screen.findByRole('button', { name: 'Aceptar colegio' })
    expect(fetch.mock.calls.filter(([u]) => String(u).endsWith('/nube/aprobaciones'))).toHaveLength(0)
    await userEvent.click(boton)
    expect(await screen.findByLabelText('Enlace de acceso')).toHaveValue(enlace)
    expect(screen.getByText(/No se pudo enviar el correo/)).toBeInTheDocument()
  })
})

describe('landing', () => {
  it('en Cloud muestra los planes con sus precios', async () => {
    fijarPortal({ modo: 'cloud' })
    simularApi({ '/nube/planes': [200, { planes: PLANES }] })
    renderizarEn('/')
    expect(await screen.findByRole('link', { name: 'Contratar plan Académico' })).toHaveAttribute(
      'href',
      '/comprar/academico',
    )
    expect(screen.getByText('S/ 449')).toBeInTheDocument()
    expect(screen.getByText(/40 días calendario/)).toBeInTheDocument()
  })

  it('la versión web no tiene planes ni compra, y muestra los datos del colegio', async () => {
    fijarPortal({ modo: 'web', nombre: 'I. E. P. El Señor es mi Pastor', telefono: '943123456' })
    simularApi({})
    const { router } = renderizarEn('/')
    expect(await screen.findByText('943123456')).toBeInTheDocument()
    expect(screen.queryByText(/Planes Cloud/)).not.toBeInTheDocument()
    await act(() => router.navigate('/comprar/academico'))
    expect(screen.queryByText(/Contratar el plan/)).not.toBeInTheDocument()
  })
})

const COMPRA: Compra = {
  clave: 'k'.repeat(40),
  pedido: 'AYNI-270101-008',
  plan: 'academico',
  plan_nombre: 'Académico',
  institucion: 'I. E. P. Los Andes',
  administrador: 'Carlos Medina',
  correo: 'direccion@losandes.edu.pe',
  comprobante: 'FACTURA',
  importe: 449,
  estado: 'CREADA',
  vigencia_desde: null,
  vigencia_hasta: null,
  renovacion: false,
}

describe('compra del plan', () => {
  it('valida los datos, crea el pedido y paga en la pasarela simulada', async () => {
    fijarPortal({ modo: 'cloud' })
    const ruta = `/nube/compras/${COMPRA.clave}`
    const pagada: Compra = {
      ...COMPRA,
      estado: 'PAGADA',
      vigencia_desde: '2027-01-01T10:00:00-05:00',
      vigencia_hasta: '2027-01-31T10:00:00-05:00',
    }
    const fetch = simularApi({
      '/nube/planes': [200, { planes: PLANES }],
      'POST /nube/compras': [201, COMPRA],
      [`GET ${ruta}`]: [200, COMPRA],
      [`POST ${ruta}/pago-simulado`]: [200, pagada],
    })
    renderizarEn('/comprar/academico')
    await userEvent.click(await screen.findByRole('button', { name: /Continuar al pago/ }))
    expect(await screen.findByText(/El RUC tiene 11 dígitos/)).toBeInTheDocument()
    expect(screen.getByText('Debes aceptar las condiciones para continuar.')).toBeInTheDocument()

    await userEvent.type(screen.getByLabelText('Nombre de la institución'), COMPRA.institucion)
    await userEvent.type(screen.getByLabelText('Nombre del administrador'), COMPRA.administrador)
    await userEvent.type(screen.getByLabelText('Correo institucional'), COMPRA.correo)
    await userEvent.type(screen.getByLabelText('RUC para la factura'), '20123456789')
    await userEvent.click(screen.getByRole('checkbox'))
    await userEvent.click(screen.getByRole('button', { name: /Continuar al pago/ }))

    // La pasarela no tiene campos de tarjeta donde escribir
    expect(await screen.findByRole('heading', { name: 'Completa tu pago' })).toBeInTheDocument()
    expect(screen.queryAllByRole('textbox')).toHaveLength(0)
    expect(cuerpoEnviado(fetch, '/nube/compras')).toMatchObject({ plan: 'academico', ruc: '20123456789', acepto: true })

    await userEvent.click(screen.getByRole('button', { name: /Pagar S\/\s449,00/ }))
    expect(await screen.findByRole('heading', { name: 'Pago confirmado', level: 1 })).toBeInTheDocument()
    expect(screen.getByText('AYNI-270101-008')).toBeInTheDocument()
    expect(cuerpoEnviado(fetch, 'pago-simulado')).toEqual({ resultado: 'aprobado' })
  })

  it('si el pago se rechaza deja reintentar', async () => {
    fijarPortal({ modo: 'cloud' })
    simularApi({ [`/nube/compras/${COMPRA.clave}`]: [200, { ...COMPRA, estado: 'RECHAZADA' }] })
    renderizarEn(`/pedido/${COMPRA.clave}`)
    expect(await screen.findByText('No aprobado')).toBeInTheDocument()
    expect(screen.getByRole('link', { name: 'Reintentar el pago' })).toHaveAttribute('href', `/pago/${COMPRA.clave}`)
  })

  it('activa el espacio con una contraseña de 12 caracteres y muestra el código del colegio', async () => {
    fijarPortal({ modo: 'cloud' })
    const clave = 'Colegio#2027ab'
    simularApi({
      '/institucion': [200, PORTAL],
      'POST /nube/invitaciones/ver': [
        200,
        { institucion: PORTAL.nombre, administrador: 'Carlos', correo: COMPRA.correo, plan: 'Académico' },
      ],
      'POST /nube/invitaciones/activar': [201, { codigo: 'los-andes', usuario: COMPRA.correo }],
    })
    renderizarEn(`/activar?token=${'t'.repeat(40)}`)
    await userEvent.type(await screen.findByLabelText('Nueva contraseña'), 'Corta#1a')
    await userEvent.type(screen.getByLabelText('Repite la contraseña'), 'Corta#1a')
    await userEvent.click(screen.getByRole('button', { name: 'Activar mi acceso' }))
    expect(await screen.findByText(/al menos 12 caracteres/)).toBeInTheDocument()

    for (const campo of ['Nueva contraseña', 'Repite la contraseña']) {
      await userEvent.clear(screen.getByLabelText(campo))
      await userEvent.type(screen.getByLabelText(campo), clave)
    }
    await userEvent.click(screen.getByRole('button', { name: 'Activar mi acceso' }))
    expect(await screen.findByTestId('codigo-colegio')).toHaveTextContent('los-andes')
    expect(colegio.leer()).toBe('los-andes')
  })
})

describe('planes y suscripción', () => {
  it('compara los planes, marca el actual y bloquea los que no alcanzan', async () => {
    comoAdmin('/admin/plan', {})
    const tabla = await screen.findByRole('table', { name: 'Comparación de los planes Cloud' })
    expect(within(tabla).getByText('Plan actual')).toBeInTheDocument()
    expect(within(tabla).getByRole('button', { name: 'Supera el cupo del plan' })).toBeDisabled()
    expect(within(tabla).getByRole('link', { name: 'Cambiar a plan Institucional' })).toHaveAttribute(
      'href',
      '/comprar/institucional',
    )
    expect(screen.getByRole('progressbar', { name: /Predicciones: 2.212 \/ 3.000/ })).toBeInTheDocument()
  })

  it('con el plan vencido explica las fechas y ofrece renovar o exportar', async () => {
    comoAdmin('/admin/plan', { '/admin/plan': [200, miPlan({ estado: 'VENCIDO' })] })
    expect(await screen.findByRole('heading', { name: 'Tu plan venció' })).toBeInTheDocument()
    expect(screen.getByText(/13 de marzo de 2027/)).toBeInTheDocument()
    expect(screen.getByRole('link', { name: 'Renovar plan' })).toHaveAttribute('href', '/comprar/academico')
    expect(screen.getByRole('button', { name: 'Exportar datos' })).toBeEnabled()
  })

  it('la versión web no muestra el plan en el menú', async () => {
    comoAdmin(
      '/admin/configuracion',
      { '/admin/institucion': [200, { institucion: { nombre: 'Colegio' } }] },
      {
        modo: 'web',
        nombre: 'Colegio',
      },
    )
    const menu = await screen.findByRole('complementary', { name: 'Menú principal' })
    expect(within(menu).getByRole('link', { name: 'Configuración institucional' })).toBeInTheDocument()
    expect(within(menu).queryByRole('link', { name: 'Planes y suscripción' })).not.toBeInTheDocument()
  })
})

describe('configuración institucional', () => {
  it('muestra la vista previa en vivo, valida y guarda', async () => {
    const institucion = { nombre: 'I. E. P. Los Andes', direccion: null, telefono: null, correo: null, idioma: 'es' }
    const fetch = comoAdmin('/admin/configuracion', {
      '/admin/institucion': [200, { institucion }],
      'PUT /admin/institucion/identidad': [200, { mensaje: 'Guardamos la configuración.' }],
      '/institucion': [200, PORTAL],
    })
    await userEvent.type(await screen.findByLabelText('Teléfono institucional'), '12')
    await userEvent.click(screen.getByRole('button', { name: 'Guardar cambios' }))
    expect(await screen.findByText('El teléfono tiene de 6 a 9 dígitos.')).toBeInTheDocument()

    await userEvent.type(screen.getByLabelText('Teléfono institucional'), '3456789')
    await userEvent.type(screen.getByLabelText('Misión'), 'Educar con valores.')
    const vista = screen.getByLabelText('Vista previa del portal')
    expect(vista).toHaveTextContent('Educar con valores.')
    await userEvent.selectOptions(screen.getByLabelText('Idioma del portal'), 'en')
    expect(within(vista).getByText('Mission')).toBeInTheDocument()

    await userEvent.click(screen.getByRole('button', { name: 'Guardar cambios' }))
    expect(await screen.findByText('Guardamos la configuración.')).toBeInTheDocument()
    expect(cuerpoEnviado(fetch, '/admin/institucion/identidad')).toMatchObject({ telefono: '123456789', idioma: 'en' })
  })

  it('rechaza un logo que no es imagen sin enviarlo', async () => {
    const fetch = comoAdmin('/admin/configuracion', { '/admin/institucion': [200, { institucion: { nombre: 'X' } }] })
    const campo = await screen.findByLabelText('Archivo del logo')
    await userEvent.upload(campo, new File(['x'], 'logo.svg', { type: 'image/svg+xml' }), { applyAccept: false })
    expect(await screen.findByText('Sube el logo en PNG, JPG o WebP.')).toBeInTheDocument()
    expect(fetch.mock.calls.some(([u]) => String(u).endsWith('/admin/institucion/logo'))).toBe(false)
  })
})

describe('llamadas a Dirección', () => {
  it('lista cuántas tuvo en el año y registra una nueva', async () => {
    const fetch = comoAdmin('/admin/incidencias?vista=direccion', {
      '/admin/incidencias': [
        200,
        { datos: [], total: 0, pagina: 1, por_pagina: 10, ultima_pagina: 1, resumen: {}, tipos: [], aulas: [] },
      ],
      '/admin/llamadas': [
        200,
        {
          datos: [
            {
              id: 1,
              fecha: '2026-11-03',
              motivo: 'Conversación por tardanzas repetidas',
              cita_apoderado: true,
              acuerdo: null,
              estudiante: { matricula_id: 9, nombre: 'Diego Ramírez', codigo: 'E-2026-105' },
              aula: '3.º B',
              en_el_anio: 3,
              registrado_por: 'Ana Torres',
            },
          ],
          pagina: 1,
          por_pagina: 10,
          total: 1,
        },
      ],
      '/admin/incidencias/estudiantes': [
        200,
        { estudiantes: [{ matricula_id: 9, nombre: 'Diego Ramírez', codigo: 'E-2026-105', aula: '3.º B' }] },
      ],
      'POST /admin/llamadas': [201, { mensaje: 'Registramos la llamada.', id: 2 }],
    })
    expect((await screen.findAllByText('Se citó al apoderado')).length).toBeGreaterThan(0)
    await userEvent.click(screen.getByRole('button', { name: /Guardar llamada/ }))
    expect(await screen.findByText('Elige al estudiante.')).toBeInTheDocument()
    expect(screen.getByText('Describe el motivo en 10 a 300 caracteres.')).toBeInTheDocument()
    await waitFor(() => expect(cuerpoEnviado(fetch, '/admin/llamadas')).toBeUndefined())
  })
})
