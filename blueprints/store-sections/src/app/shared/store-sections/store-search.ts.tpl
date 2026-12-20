import { InjectionToken, type Provider } from '@angular/core';

import type { SaSearchResult, SaSearchSource } from '@shared/components';
import { sampleProducts } from './section-content';

/** Los productos de muestra que se pueden encontrar mientras no hay catálogo. */
const SAMPLE_COUNT = 8;

const normalized = (text: string): string =>
  text
    .normalize('NFD')
    .replace(/\p{Diacritic}/gu, '')
    .toLowerCase();

/** Busca entre los productos de muestra por su nombre, sin distinguir mayúsculas ni tildes. */
export const sampleProductSearch: SaSearchSource = (term) => {
  const wanted = normalized(term.trim());
  return sampleProducts(SAMPLE_COUNT)
    .map((product, index): SaSearchResult => ({ id: `sample-${index}`, title: product.name, subtitle: product.price, icon: 'ShoppingCart', link: '/tienda' }))
    .filter((result) => normalized(result.title).includes(wanted));
};

/**
 * De dónde salen los resultados del buscador del header de la tienda. Por defecto, los productos de muestra; la tienda lo
 * reemplaza con `provideStoreSearch(...)` para buscar en su catálogo.
 */
export const STORE_SEARCH_SOURCE = new InjectionToken<SaSearchSource>('STORE_SEARCH_SOURCE', { providedIn: 'root', factory: () => sampleProductSearch });

/**
 * La fuente del buscador de la tienda. `factory` corre en contexto de inyección: puede pedir un servicio HTTP y devolver
 * la función que consulta (un arreglo, una promesa o un observable de resultados con `link`).
 */
export function provideStoreSearch(factory: () => SaSearchSource): Provider {
  return { provide: STORE_SEARCH_SOURCE, useFactory: factory };
}
