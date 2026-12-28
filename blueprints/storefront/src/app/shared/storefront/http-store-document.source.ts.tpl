import { Injectable } from '@angular/core';

import { apiRequest } from '@core/http/api-request';
import { StoreDocumentSource } from './store-document';

/**
 * El diseño que publica el backoffice, desde tu API: `GET /api/storefront` → `{ storeDesign, storePalette }`. Es lectura
 * pública; la tienda la pide al prerenderizar, así que `API_ORIGIN` lleva la dirección completa.
 */
@Injectable()
export class HttpStoreDocumentSource extends StoreDocumentSource {
  override load(): Promise<unknown> {
    return apiRequest<unknown>('/api/storefront', { timeout: 10000 });
  }
}
