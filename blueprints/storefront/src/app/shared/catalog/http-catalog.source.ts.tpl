import { Injectable } from '@angular/core';

import { apiRequest } from '@core/http/api-request';
import type { CartProduct } from '@shared/cart/cart-products.service';
import type { ProductPage, ProductQuery, StoreProduct } from '@shared/store-sections/store-products';
import { CatalogSource } from './catalog.source';

/**
 * El catálogo publicado, desde tu API. Endpoints que espera (cámbialos por los tuyos), todos de lectura pública salvo el
 * «me gusta»: `GET /api/products` → los de la portada; `GET /api/products/search?text=&category=&type=&brand=&size=&page=&pageSize=`
 * → `ProductPage`; `GET /api/products/:address` → el producto o `null`; `POST /api/cart/products` con `{ ids }`;
 * `POST /api/products/:id/like` con `{ liked, visitor }` → `{ likes }` (cuenta uno por navegador y producto).
 */
@Injectable()
export class HttpCatalogSource extends CatalogSource {
  override products(): Promise<readonly StoreProduct[]> {
    return apiRequest<readonly StoreProduct[]>('/api/products', { timeout: 10000 });
  }

  override search(query: ProductQuery): Promise<ProductPage> {
    const params = new URLSearchParams(Object.entries(query).map(([key, value]) => [key, String(value)]));
    return apiRequest<ProductPage>(`/api/products/search?${params}`);
  }

  override product(address: string): Promise<StoreProduct | null> {
    return apiRequest<StoreProduct | null>(`/api/products/${encodeURIComponent(address)}`);
  }

  override cartProducts(ids: readonly string[]): Promise<readonly CartProduct[]> {
    return apiRequest<readonly CartProduct[]>('/api/cart/products', { method: 'POST', body: { ids } });
  }

  override async like(productId: string, liked: boolean, visitor: string): Promise<number | null> {
    const { likes } = await apiRequest<{ likes: number }>(`/api/products/${encodeURIComponent(productId)}/like`, { method: 'POST', body: { liked, visitor } });
    return typeof likes === 'number' ? likes : null;
  }
}
