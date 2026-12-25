/**
 * Los datos del negocio que el panel muestra: en las respuestas del chat y del buzón, en los reportes y en los archivos
 * que se descargan. Cámbialos por los tuyos; la moneda está en `shared/utils/format-price.ts`.
 */
export const BUSINESS = {
  /** El nombre como lo leen los clientes («Soporte <nombre>», el remitente de los correos). */
  name: '__PROJECT_NAME__',
  /** El logo que acompaña lo que escribe el negocio (en `public/`). */
  logo: '/favicon.ico',
  /** El sitio público, para los enlaces de los correos. */
  site: 'https://ejemplo.com',
  /**
   * La zona horaria del negocio: los reportes cuentan los días en ella, esté donde esté quien los mira. Por defecto, la
   * del navegador; pon la tuya (`'America/Mexico_City'`, `'Europe/Madrid'`…).
   */
  timeZone: Intl.DateTimeFormat().resolvedOptions().timeZone,
} as const;
