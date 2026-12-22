import base from './playwright.config'

// Versión Cloud: AYNI_URL apunta al proyecto ayni-nube y AYNI_CORREOS_URL a su bandeja de prueba.
export default { ...base, testDir: './nube', globalSetup: undefined, workers: 1, reporter: [['list'], ['junit', { outputFile: '/reportes/e2e-nube.xml' }]] } as typeof base
