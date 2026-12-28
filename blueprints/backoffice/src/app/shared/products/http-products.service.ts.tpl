import { Injectable } from '@angular/core';

import { apiRequest, type ApiMessages } from '@core/http/api-request';
import { ProductsService, STOCK_CHANGED, type OptionKind, type ProductInput, type ProductList, type ProductOption } from './products.service';

const MESSAGES: ApiMessages = (status, code) =>
  status === 403 ? 'No tienes permiso para esta acción.' : code === 'STOCK_CHANGED' ? STOCK_CHANGED : code === 'INVALID_PRODUCT' ? 'Revisa los datos: nombre, precio, variantes sin repetir y fotos ya subidas.' : 'No se pudo completar la operación. Inténtalo nuevamente.';

/**
 * Los productos contra tu API. Endpoints que espera (cámbialos por los tuyos): `GET /api/products` → `ProductList`;
 * `PUT /api/products` con `{ product }` (409 `STOCK_CHANGED` si las unidades se
 * movieron desde que se leyeron, comparando `from` y `was` de cada variante); `DELETE /api/products?id=`; `PUT /api/product-options` con `{ kind, name }` →
 * la opción creada; `DELETE /api/product-options?id=`.
 */
@Injectable()
export class HttpProductsService extends ProductsService {
  protected override fetchList(): Promise<ProductList> {
    return apiRequest<ProductList>('/api/products', { messages: MESSAGES });
  }

  protected override async put(product: ProductInput): Promise<void> {
    await apiRequest('/api/products', { method: 'PUT', body: { product }, messages: MESSAGES });
  }

  protected override async delete(id: string): Promise<void> {
    await apiRequest(`/api/products?id=${encodeURIComponent(id)}`, { method: 'DELETE', messages: MESSAGES });
  }

  protected override putOption(kind: OptionKind, name: string): Promise<ProductOption> {
    return apiRequest<ProductOption>('/api/product-options', { method: 'PUT', body: { kind, name }, messages: MESSAGES });
  }

  protected override async deleteOption(id: string): Promise<void> {
    await apiRequest(`/api/product-options?id=${encodeURIComponent(id)}`, { method: 'DELETE', messages: MESSAGES });
  }
}
