import { inject } from '@angular/core';
import { RenderMode, type ServerRoute } from '@angular/ssr';

import { CatalogSource } from '@shared/catalog/catalog.source';
import { StoreDocumentSource, sanitizeStoreDocument } from '@shared/storefront/store-document';

/** Las direcciones de los productos publicados, para prerenderizar su ficha y la página de su marca. */
async function publishedProducts() {
  const { items } = await inject(CatalogSource).search({ text: '', category: '', type: '', brand: '', size: '', page: 0, pageSize: 500 });
  return items;
}

/**
 * Como el portfolio: todo lo público se prerenderiza al compilar (`outputMode: "static"`), sin servidor que correr. Las
 * páginas del diseño, las fichas de producto y las de marca salen en HTML para Google; la cuenta, el carrito y el pedido,
 * que son de cada cliente, se dibujan en su navegador. Si tu catálogo cambia más seguido de lo que compilas, cambia las
 * fichas a `RenderMode.Server` en un host que corra el servidor de Angular.
 */
export const serverRoutes: ServerRoute[] = [
  { path: '', renderMode: RenderMode.Prerender },
  ...['sign-in', 'profile', 'profile/:slug', 'orders', 'shopping-cart', 'shopping-cart/checkout'].map((path) => ({ path, renderMode: RenderMode.Client }) as const),
  {
    path: 'product/:id',
    renderMode: RenderMode.Prerender,
    async getPrerenderParams() {
      return (await publishedProducts()).map((product) => ({ id: product.slug || product.id }));
    },
  },
  {
    path: 'brand/:brand',
    renderMode: RenderMode.Prerender,
    async getPrerenderParams() {
      const brands = new Set((await publishedProducts()).map((product) => product.brand).filter((brand): brand is string => !!brand));
      return [...brands].map((brand) => ({ brand }));
    },
  },
  {
    path: ':page',
    renderMode: RenderMode.Prerender,
    async getPrerenderParams() {
      const { storeDesign } = sanitizeStoreDocument(await inject(StoreDocumentSource).load());
      return storeDesign.pages.map((page) => ({ page: page.slug }));
    },
  },
  { path: '**', renderMode: RenderMode.Client },
];
