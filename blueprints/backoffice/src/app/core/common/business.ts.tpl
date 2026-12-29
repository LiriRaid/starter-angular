/**
 * Los datos del negocio que el panel muestra: en las respuestas del chat y del buzón, en los reportes y en los archivos
 * que se descargan. Cámbialos por los tuyos; la moneda está en `shared/utils/format-price.ts`.
 */
export const BUSINESS = {
  /** El nombre como lo leen los clientes («Soporte <nombre>», el remitente de los correos). */
  name: '__PROJECT_NAME__',
  /** El logo del negocio en el inicio de sesión y en los correos (en `public/`). */
  logo: '/favicon.ico',
  /** La foto con la que el negocio escribe en el chat y en el buzón (en `public/` o una dirección); vacía, salen sus iniciales. */
  photo: '',
  /** El sitio público, para los enlaces de los correos. */
  site: 'https://ejemplo.com',
  /**
   * La zona horaria del negocio: los reportes cuentan los días en ella, esté donde esté quien los mira. Por defecto, la
   * del navegador; pon la tuya (`'America/Mexico_City'`, `'Europe/Madrid'`…).
   */
  timeZone: Intl.DateTimeFormat().resolvedOptions().timeZone,
} as const;
