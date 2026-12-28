import { Injectable } from '@angular/core';

import { apiRequest } from '@core/http/api-request';
import { parseCartLine, type CartLine } from '@shared/cart/cart.service';
import { OrdersService, type AccountHint, type BankAccount, type DeliveryDetails, type Order, type SavedAddress } from './orders.service';

const MESSAGES: Readonly<Record<string, string>> = {
  TOO_MANY_OPEN: 'Hay demasiados pedidos abiertos con tus datos. Espera a que revisemos uno o cancela uno sin pagar.',
  PRODUCT_UNAVAILABLE: 'Uno de los productos ya no está disponible. Revisa tu carrito.',
  OUT_OF_STOCK: 'No quedan suficientes unidades de un producto. Revisa tu carrito.',
  ORDER_CHANGED: 'Eso ya cambió. Vuelve a cargar la página.',
  TOO_MANY_ADDRESSES: 'Puedes guardar hasta 10 direcciones.',
  INVALID_DATA: 'Revisa tus datos: alguno no es válido.',
  UNAUTHORIZED: 'Entra a tu cuenta para continuar.',
};

/** Cada cuánto se pregunta si un pedido cambió, mientras no tengas avisos en vivo (WebSocket o eventos del servidor). */
const WATCH_EVERY_MS = 30_000;

/**
 * Los pedidos contra tu API, con la sesión del cliente. Endpoints que espera (cámbialos por los tuyos):
 * `GET /api/me/hint` → `AccountHint`; `GET|POST /api/me/addresses`, `PUT|DELETE /api/me/addresses/:id`,
 * `POST /api/me/addresses/:id/default` → la lista; `GET /api/me/profile`; `POST /api/me/orders` con `{ details, items }`
 * → `Order`; `GET /api/me/orders` → `{ orders, bankAccounts }`; `POST /api/me/orders/:id/cancel`;
 * `POST /api/me/orders/:id/receipt` con el archivo en `receipt` → `Order`; `GET /api/me/receipt?path=` → `{ url }`.
 * Tu backend manda los correos del pedido.
 */
@Injectable()
export class HttpOrdersService extends OrdersService {
  override hint(): Promise<AccountHint> {
    return apiRequest<AccountHint>('/api/me/hint', { messages: MESSAGES });
  }

  override addresses(): Promise<readonly SavedAddress[]> {
    return apiRequest<readonly SavedAddress[]>('/api/me/addresses', { messages: MESSAGES });
  }

  override saveAddress(details: DeliveryDetails, id: string | null): Promise<readonly SavedAddress[]> {
    return id
      ? apiRequest<readonly SavedAddress[]>(`/api/me/addresses/${id}`, { method: 'PUT', body: details, messages: MESSAGES })
      : apiRequest<readonly SavedAddress[]>('/api/me/addresses', { method: 'POST', body: details, messages: MESSAGES });
  }

  override setDefaultAddress(id: string): Promise<readonly SavedAddress[]> {
    return apiRequest<readonly SavedAddress[]>(`/api/me/addresses/${id}/default`, { method: 'POST', messages: MESSAGES });
  }

  override deleteAddress(id: string): Promise<readonly SavedAddress[]> {
    return apiRequest<readonly SavedAddress[]>(`/api/me/addresses/${id}`, { method: 'DELETE', messages: MESSAGES });
  }

  override profile(): Promise<DeliveryDetails | null> {
    return apiRequest<DeliveryDetails | null>('/api/me/profile', { messages: MESSAGES });
  }

  override place(details: DeliveryDetails, lines: readonly CartLine[]): Promise<Order> {
    return apiRequest<Order>('/api/me/orders', { method: 'POST', body: { details, items: lines.map(parseCartLine) }, messages: MESSAGES });
  }

  override mine(): Promise<{ readonly orders: readonly Order[]; readonly bankAccounts: readonly BankAccount[] }> {
    return apiRequest('/api/me/orders', { messages: MESSAGES });
  }

  override cancel(orderId: string): Promise<Order> {
    return apiRequest<Order>(`/api/me/orders/${orderId}/cancel`, { method: 'POST', messages: MESSAGES });
  }

  override async receiptUrl(path: string): Promise<string> {
    const { url } = await apiRequest<{ url: string }>(`/api/me/receipt?path=${encodeURIComponent(path)}`).catch(() => {
      throw new Error('No se pudo abrir tu comprobante.');
    });
    return url;
  }

  override watch(listener: () => void): () => void {
    const timer = setInterval(listener, WATCH_EVERY_MS);
    return () => clearInterval(timer);
  }

  protected override sendReceipt(orderId: string, file: File): Promise<Order> {
    const form = new FormData();
    form.append('receipt', file);
    return apiRequest<Order>(`/api/me/orders/${orderId}/receipt`, { method: 'POST', body: form, timeout: 60000, messages: MESSAGES });
  }
}
