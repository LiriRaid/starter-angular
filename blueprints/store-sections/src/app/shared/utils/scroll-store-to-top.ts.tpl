/**
 * Lleva la tienda al inicio. Donde hay puntero la página scrollea dentro de `__PREFIX__-root` (ver `scrollbar-styles.css`); en las
 * pantallas táctiles, la ventana. Sin ventana, como en el servidor, no hace nada.
 */
export function scrollStoreToTop(doc: Document, behavior: ScrollBehavior = 'auto'): void {
  const view = doc.defaultView;
  if (!view) return;
  const root = doc.querySelector('__PREFIX__-root');
  const inContainer = root !== null && /(auto|scroll)/.test(view.getComputedStyle(root).overflowY);
  (inContainer ? root : view).scrollTo({ top: 0, behavior });
}
