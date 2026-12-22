import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { createBrowserRouter, RouterProvider } from 'react-router'
import { z } from 'zod'
import { ProveedorAvisos } from './components/ui/avisos'
import { ProveedorSesion } from './lib/sesion-proveedor'
import { cargarPortal } from './lib/portal'
import { colegio } from './lib/sesion'
import { rutas } from './rutas'
import './index.css'

// La política de contenido (CSP) no permite eval: Zod valida sin compilar funciones
z.config({ jitless: true })

// Los enlaces de los correos traen el colegio: /ingresar?colegio=los-andes
const pedido = new URLSearchParams(window.location.search).get('colegio')
if (pedido && colegio.valido(pedido)) colegio.guardar(pedido)
void cargarPortal()

const router = createBrowserRouter(rutas, {
  basename: import.meta.env.BASE_URL.replace(/\/$/, '') || '/',
})

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <ProveedorAvisos>
      <ProveedorSesion>
        <RouterProvider router={router} />
      </ProveedorSesion>
    </ProveedorAvisos>
  </StrictMode>,
)
