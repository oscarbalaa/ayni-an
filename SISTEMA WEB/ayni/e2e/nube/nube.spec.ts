import { expect, test, type APIRequestContext, type Page } from '@playwright/test'
import { sinDesbordeHorizontal } from '../pruebas/cuentas'

// Unidad III, versión Cloud - RF-74 a RF-80
// Recorrido completo: planes → prueba gratis → correo → activación → ingreso → pago simulado. Cada corrida crea dos colegios.

const CORREOS = process.env.AYNI_CORREOS_URL ?? 'http://localhost:8026'
const CAPTURAS = process.env.AYNI_CAPTURAS
const CLAVE = 'Colegio#2027ab'
const marca = Date.now().toString(36)

async function capturar(page: Page, nombre: string) {
  if (!CAPTURAS) return
  await page.evaluate(() => window.scrollTo(0, 0))
  await page.evaluate(() => document.fonts.ready)
  await page.screenshot({ path: `${CAPTURAS}/${test.info().project.name}/${nombre}.png`, fullPage: true, animations: 'disabled' })
}

/** Ruta /activar?token=… del último correo enviado a esa dirección */
async function enlace(request: APIRequestContext, correo: string) {
  let ruta = ''
  await expect(async () => {
    const lista = await (await request.get(`${CORREOS}/api/v1/search?query=${encodeURIComponent(`to:${correo}`)}`)).json()
    const mensaje = await (await request.get(`${CORREOS}/api/v1/message/${lista.messages[0].ID}`)).json()
    ruta = mensaje.Text.match(/\/activar\?token=[\w-]+/)[0]
  }).toPass({ timeout: 20_000 })
  return ruta
}

async function activar(page: Page, ruta: string) {
  await page.goto(ruta)
  await page.getByLabel('Nueva contraseña').fill(CLAVE)
  await page.getByLabel('Repite la contraseña').fill(CLAVE)
  await page.getByRole('button', { name: 'Activar mi acceso' }).click()
  await expect(page.getByTestId('codigo-colegio')).toBeVisible({ timeout: 60_000 })
  return (await page.getByTestId('codigo-colegio').textContent())!
}

async function ingresar(page: Page, correo: string) {
  await page.getByRole('link', { name: 'Ingresar' }).click()
  await expect(page.getByTestId('captcha-imagen')).toBeVisible()
  await page.getByLabel('Usuario').fill(correo)
  await page.getByLabel('Contraseña', { exact: true }).fill(CLAVE)
  await page.getByLabel('Código de verificación').fill('AAAAA')
  await page.getByRole('button', { name: 'Ingresar' }).click()
  // Con la barra: /ingresar/administracion también contiene /admin
  await expect(page).toHaveURL((url) => url.pathname === '/admin')
}

test('la portada muestra los cuatro planes y sus precios (RF-76)', async ({ page }) => {
  await page.goto('/')
  for (const precio of ['S/ 199', 'S/ 449', 'S/ 899']) await expect(page.getByText(precio, { exact: true })).toBeVisible()
  await sinDesbordeHorizontal(page)
  await capturar(page, '60-cloud-planes')
})

test('el ingreso pide el código del colegio y avisa si no existe (RF-75)', async ({ page }) => {
  await page.goto('/ingresar/docente')
  await expect(page.getByLabel('Código de tu colegio')).toBeVisible()
  await capturar(page, '63-cloud-codigo')
  await page.getByLabel('Código de tu colegio').fill('no-existe')
  await page.getByRole('button', { name: 'Continuar' }).click()
  await expect(page.getByText('No encontramos un colegio con ese código.')).toBeVisible()
})

test.describe('recorrido completo', () => {
  test.skip(({ isMobile }) => isMobile, 'Solo en PC: crea colegios')
  test.setTimeout(process.env.AYNI_LENTO ? 1_200_000 : 240_000)

  test('exploración gratis: registro, correo, activación de un solo uso y espacio vacío (RF-75, RF-77, RF-79)', async ({ page, request }) => {
    const correo = `gratis-${marca}@colegio.example`
    await page.goto('/explorar')
    await page.getByLabel('Nombre de la institución').fill(`I. E. P. Prueba ${marca}`)
    await page.getByLabel('Nombre del administrador').fill('Ana Torres')
    await page.getByLabel('Correo institucional').fill(correo)
    await page.getByRole('checkbox').check()
    await capturar(page, '61-cloud-registro')
    await page.getByRole('button', { name: 'Enviarme el enlace de acceso' }).click()
    await expect(page.getByRole('heading', { name: 'Revisa tu correo' })).toBeVisible()

    const ruta = await enlace(request, correo)
    const codigo = await activar(page, ruta)
    await capturar(page, '62-cloud-activado')
    await ingresar(page, correo)
    const token = await page.evaluate(() => localStorage.getItem('ayni.token'))
    const cabeceras = { Authorization: `Bearer ${token}`, 'X-Colegio': codigo }
    expect((await (await request.get('/api/v1/admin/estudiantes', { headers: cabeceras })).json()).total).toBe(0)
    // El token de un colegio no sirve en otro
    expect((await request.get('/api/v1/admin/estudiantes', { headers: { ...cabeceras, 'X-Colegio': 'iesmp' } })).status()).toBe(401)

    await page.goto('/admin/plan')
    await expect(page.getByRole('heading', { name: 'Planes y suscripción', level: 1 })).toBeVisible()
    await expect(page.getByText(/un salón con un máximo de 40 estudiantes/)).toBeVisible()
    await capturar(page, '65-cloud-mi-plan')

    await page.context().clearCookies()
    await page.goto(ruta)
    await expect(page.getByText('El enlace ya no sirve')).toBeVisible()
  })

  test('compra de un plan con pago simulado, sin pedir tarjeta (RF-78)', async ({ page, request }) => {
    const correo = `compra-${marca}@colegio.example`
    await page.goto('/comprar/esencial')
    await page.getByLabel('Nombre de la institución').fill(`I. E. P. Compra ${marca}`)
    await page.getByLabel('Nombre del administrador').fill('Luis Rojas')
    await page.getByLabel('Correo institucional').fill(correo)
    await page.getByLabel('RUC para la factura').fill('20123456789')
    await page.getByRole('checkbox').check()
    await page.getByRole('button', { name: /Continuar al pago/ }).click()
    await expect(page.getByRole('heading', { name: 'Completa tu pago' })).toBeVisible()
    await expect(page.getByRole('textbox')).toHaveCount(0)
    await capturar(page, '64-cloud-pago')

    await page.getByLabel('Respuesta de la pasarela').selectOption('rechazado')
    await page.getByRole('button', { name: /^Pagar/ }).click()
    await expect(page.getByText('No aprobado')).toBeVisible()
    await page.getByRole('link', { name: 'Reintentar el pago' }).click()
    await page.getByRole('button', { name: /^Pagar/ }).click()
    await expect(page.getByRole('heading', { name: 'Pago confirmado', level: 1 })).toBeVisible()
    await capturar(page, '66-cloud-pago-confirmado')

    await activar(page, await enlace(request, correo))
    await ingresar(page, correo)
    await page.goto('/admin/plan')
    await expect(page.getByText(/Plan actual · Vigente hasta/)).toBeVisible()
  })
})
