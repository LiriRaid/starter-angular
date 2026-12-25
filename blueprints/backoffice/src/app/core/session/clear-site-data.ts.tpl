/**
 * Borra lo que este sitio guarda en el navegador: su almacenamiento, sus cachés y la sesión de ejemplo. Solo alcanza a
 * este sitio. Si tu backend guarda la sesión en una cookie `httpOnly`, agrega aquí la llamada que la borra
 * (`POST /api/auth/clear` con `Clear-Site-Data: "cookies"`).
 */
export async function clearSiteData(): Promise<void> {
  try {
    localStorage.clear();
    sessionStorage.clear();
    if (typeof caches !== 'undefined') await Promise.all((await caches.keys()).map((key) => caches.delete(key)));
  } catch {
    throw new Error('No se pudo borrar todo. Inténtalo de nuevo.');
  }
}
