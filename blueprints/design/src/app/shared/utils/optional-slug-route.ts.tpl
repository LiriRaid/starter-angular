import type { UrlMatcher, UrlSegment } from '@angular/router';

/** La pantalla con y sin `/:slug` es la misma ruta: al abrir un elemento solo cambia la dirección. */
export const optionalSlug: UrlMatcher = (segments) => {
  if (segments.length > 1) return null;
  const posParams: Record<string, UrlSegment> = {};
  if (segments[0]) posParams['slug'] = segments[0];
  return { consumed: segments, posParams };
};
