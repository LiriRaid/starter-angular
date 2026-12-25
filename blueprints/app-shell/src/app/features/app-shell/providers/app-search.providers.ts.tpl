import { InjectionToken, Provider, inject } from '@angular/core';

import type { SaSearchResult, SaSearchSource } from '@shared/components';
import {
  flattenNavigation,
  searchNavigation,
  type NavigationEntry,
} from '../layout/sidebar/sidebar-navigation.utils';
import { LayoutService } from '../services/layout.service';

/**
 * De dónde salen los resultados del buscador del sidebar y del header. Por defecto son las páginas de la navegación;
 * el proyecto lo reemplaza con `provideAppSearch(...)` después de `provideLayout(...)` para buscar productos, pedidos o lo que necesite.
 */
export const APP_SEARCH_SOURCE = new InjectionToken<SaSearchSource>('APP_SEARCH_SOURCE');

/** Busca entre las páginas de la navegación por su título o por el de la carpeta que las contiene; las ocultas no salen. */
function navigationSearchSource(): SaSearchSource {
  const layout = inject(LayoutService);
  return (term) =>
    searchNavigation(
      flattenNavigation(layout.getNavigationGroups(), (item) => !!item.hidden?.(item)),
      term,
    ).map(toSearchResult);
}

/**
 * La fuente del buscador. `factory` corre en contexto de inyección: puede pedir un servicio HTTP y devolver la función
 * que consulta (un arreglo, una promesa o un observable de resultados con `link`).
 */
export function provideAppSearch(factory: () => SaSearchSource = navigationSearchSource): Provider {
  return { provide: APP_SEARCH_SOURCE, useFactory: factory };
}

function toSearchResult(entry: NavigationEntry): SaSearchResult {
  return {
    id: entry.id,
    title: entry.title,
    icon: entry.icon,
    link: entry.link,
    subtitle: entry.trail.join(' › ') || undefined,
  };
}
