import { Injectable } from '@angular/core';

import { apiRequest } from '@core/http/api-request';
import { OrdersService, type AdminOrder, type OrderPage, type OrderStatus, type Popularity } from './orders.service';

const MESSAGES: Readonly<Record<string, string>> = {
  ORDER_CHANGED: 'Ese pedido ya cambió. Actualizamos la lista.',
  OUT_OF_STOCK: 'Ya no quedan esas unidades. Actualiza y revisa las existencias.',
  FORBIDDEN: 'No tienes permiso para hacer esto.',
  INVALID_ORDER_DATA: 'Revisa los datos: alguno no es válido.',
};

/**
 * Los pedidos contra tu API. Endpoints que espera (cámbialos por los tuyos): `GET /api/orders?status=&page=&size=` →
 * `OrderPage`; `PUT /api/orders` con `{ id, action: 'approve' | 'reject' | 'cancel' | 'shipping', reason?, amount? }`;
 * `POST /api/orders` con la venta en tienda; `GET /api/orders/receipt?path=` → `{ url }`; `GET /api/popularity`.
 */
@Injectable()
export class HttpOrdersService extends OrdersService {
  private readonly listeners = new Set<() => void>();

  override list(status: OrderStatus | '', page: number, size?: number): Promise<OrderPage> {
    return apiRequest<OrderPage>(`/api/orders?status=${status}&page=${page}${size ? `&size=${size}` : ''}`, { messages: MESSAGES });
  }

  override async review(id: string, approve: boolean, reason: string): Promise<void> {
    await this.change({ id, action: approve ? 'approve' : 'reject', reason });
  }

  override async cancel(id: string): Promise<void> {
    await this.change({ id, action: 'cancel' });
  }

  override async setShipping(id: string, amount: number): Promise<void> {
    await this.change({ id, action: 'shipping', amount });
  }

  override sell(productId: string, size: string, quantity: number, unitPrice: number): Promise<AdminOrder> {
    return apiRequest<AdminOrder>('/api/orders', { method: 'POST', body: { productId, size, quantity, unitPrice }, messages: MESSAGES });
  }

  override async receiptUrl(path: string): Promise<string> {
    return (await apiRequest<{ url: string }>(`/api/orders/receipt?path=${encodeURIComponent(path)}`, { messages: MESSAGES })).url;
  }

  override popularity(): Promise<Popularity> {
    return apiRequest<Popularity>('/api/popularity', { messages: MESSAGES });
  }

  /**
   * Conecta aquí tu canal en tiempo real (WebSocket, Server-Sent Events, Supabase Realtime, Pusher…) y llama a cada
   * `listener` cuando cambie un pedido: las pantallas vuelven a pedir la lista. Sin canal, se ve al recargar.
   */
  override watchReceipts(listener: () => void): () => void {
    this.listeners.add(listener);
    return () => void this.listeners.delete(listener);
  }

  private change(body: object): Promise<unknown> {
    return apiRequest('/api/orders', { method: 'PUT', body, messages: MESSAGES });
  }
}
