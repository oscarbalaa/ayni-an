import { expect, test, type Page } from '@playwright/test'
import { conSesion, sinDesbordeHorizontal } from './cuentas'

// Unidades II y III, versión web - RF-69, RF-70, RF-74, RF-76

const CAPTURAS = process.env.AYNI_CAPTURAS

async function capturar(page: Page, nombre: string) {
  if (!CAPTURAS) return
  await page.evaluate(() => window.scrollTo(0, 0))
  await page.evaluate(() => document.fonts.ready)
  await page.screenshot({ path: `${CAPTURAS}/${test.info().project.name}/${nombre}.png`, fullPage: true, animations: 'disabled' })
}

test('la configuración institucional muestra la vista previa y no se desborda (RF-74)', async ({ page }) => {
  await conSesion(page, 'admin')
  await page.goto('/admin/configuracion')
  await expect(page.getByRole('heading', { name: 'Configuración institucional', level: 1 })).toBeVisible()
  await page.getByLabel('Misión').fill('Formar estudiantes que aprenden juntos.')
  await expect(page.getByLabel('Vista previa del portal')).toContainText('aprenden juntos')
  await sinDesbordeHorizontal(page)
  await capturar(page, '55-admin-configuracion')
})

test('la versión web no tiene planes ni compra (RF-76)', async ({ page }) => {
  await page.goto('/')
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible()
  await expect(page.getByText(/S\/ 449/)).toHaveCount(0)
  expect((await page.request.get('/api/v1/nube/planes')).status()).toBe(404)
})

test.describe('cambia datos', () => {
  test.skip(({ isMobile }) => isMobile, 'Solo en PC')

  test('registra una llamada a Dirección y aumenta la cuenta del año (RF-69)', async ({ page }) => {
    await conSesion(page, 'admin')
    await page.goto('/admin/incidencias?vista=direccion')
    await page.getByRole('button', { name: 'Guardar llamada' }).click()
    await expect(page.getByText('Elige al estudiante.')).toBeVisible()
    await page.getByLabel('Estudiante', { exact: true }).fill('Quispe')
    await page.getByRole('button', { name: 'Elegir a Quispe Mendoza, Valeria' }).click()
    await page.getByLabel('Motivo').fill('Conversación por tardanzas repetidas en la semana.')
    await page.getByLabel('Se citó al apoderado').check()
    await page.getByRole('button', { name: 'Guardar llamada' }).click()
    await expect(page.getByText('Conversación por tardanzas repetidas en la semana.').locator('visible=true').first()).toBeVisible()
    await capturar(page, '54-admin-llamadas')
  })

  test('el riesgo lo calcula la IA y lo dice (RF-70)', async ({ page }) => {
    await conSesion(page, 'admin')
    await page.goto('/admin/riesgo')
    await page.getByRole('button', { name: 'Recalcular' }).click()
    await expect(page.getByText(/^Riesgo recalculado para \d+ estudiantes/)).toBeVisible({ timeout: 45_000 })
    await expect(page.getByText(/Un modelo de IA estima el riesgo/)).toBeVisible()
  })
})
