/**
 * Lleva la tienda al inicio: la ventana o, si tu aplicación se desplaza dentro de `__PREFIX__-root`, esa caja. Sin ventana, como en el
 * servidor, no hace nada.
 */
export function scrollStoreToTop(doc: Document, behavior: ScrollBehavior = 'auto'): void {
  const view = doc.defaultView;
  if (!view) return;
  const root = doc.querySelector('__PREFIX__-root');
  const inContainer = root !== null && /(auto|scroll)/.test(view.getComputedStyle(root).overflowY);
  (inContainer ? root : view).scrollTo({ top: 0, behavior });
}
