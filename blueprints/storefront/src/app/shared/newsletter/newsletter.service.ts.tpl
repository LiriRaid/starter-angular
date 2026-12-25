/**
 * El boletín de la tienda: desde fuera solo se puede agregar un correo, nunca leerlos. Mientras no conectas tu API, el de
 * ejemplo (`InMemoryNewsletterService`); con ella, `HttpNewsletterService`. Se elige en `data.providers.ts`. Si falla,
 * rechaza con el motivo en palabras del visitante.
 */
export abstract class NewsletterService {
  /** `captcha` es la prueba de persona, si tu backend la pide. */
  abstract subscribe(email: string, captcha?: string): Promise<void>;
}
