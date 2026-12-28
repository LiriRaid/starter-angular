export type OrderStatus = 'pending' | 'review' | 'rejected' | 'approved' | 'cancelled';

/** El nombre de cada estado, igual en la lista, en el pedido y en los filtros. */
export const ORDER_STATUS: Readonly<Record<OrderStatus, string>> = {
  pending: 'Sin pagar',
  review: 'En revisión',
  rejected: 'Rechazado',
  approved: 'Aprobado',
  cancelled: 'Cancelado',
};

export interface OrderItem {
  readonly name: string;
  /** La variante elegida (variante, color, capacidad…); vacía si el producto no tiene. */
  readonly size: string;
  readonly image: string;
  readonly unitPrice: number;
  readonly quantity: number;
}

export interface AdminOrder {
  readonly id: string;
  readonly number: number;
  readonly status: OrderStatus;
  /** `store`: vendido en persona; sin datos de cliente ni correos. */
  readonly channel?: 'web' | 'store';
  readonly total: number;
  /** Lo que cuesta llevarlo, una vez acordado con el cliente. */
  readonly shippingCost?: number | null;
  readonly email: string;
  readonly name: string;
  readonly phone: string;
  /** Provincia, estado o departamento. */
  readonly region: string;
  readonly city: string;
  readonly address: string;
  readonly createdAt: string;
  /** Hasta cuándo se guarda un pedido sin pagar. */
  readonly expiresAt: string | null;
  /** El comprobante de pago que subió el cliente, si tu tienda lo pide. */
  readonly receiptPath: string | null;
  readonly receiptUploadedAt: string | null;
  readonly rejectionReason: string | null;
  readonly cancelReason: 'expired' | 'customer' | 'admin' | null;
  readonly items: readonly OrderItem[];
}

/** Cuántas órdenes hay en cada estado y cuánto suman, sin importar el filtro. */
export interface OrdersSummary {
  readonly review: number;
  readonly pending: number;
  readonly approved: number;
  readonly rejected: number;
  readonly cancelled: number;
  readonly reviewAmount: number;
  readonly approvedAmount: number;
}

export interface OrderPage {
  readonly items: readonly AdminOrder[];
  readonly total: number;
  readonly inReview: number;
  readonly summary?: OrdersSummary;
}

export interface LikedProduct {
  readonly productId: string;
  readonly name: string;
  readonly image: string;
  readonly likes: number;
}

export interface Popularity {
  readonly today: readonly LikedProduct[];
  readonly week: readonly LikedProduct[];
}

export const ORDERS_PAGE_SIZE = 20;

/**
 * Los pedidos: la lista por estado, revisar el pago, cancelar, el envío, la venta en tienda y lo más gustado. Por
 * defecto, `InMemoryOrdersService` (datos de ejemplo que reaccionan a cada acción, en `provideSampleData()`). Para tu
 * backend, completa `HttpOrdersService` y dalo en `app.config.ts`: `{ provide: OrdersService, useClass: HttpOrdersService }`.
 */
export abstract class OrdersService {
  /** Sin `size`, las 20 de siempre (las que usa «Notificaciones»). */
  abstract list(status: OrderStatus | '', page: number, size?: number): Promise<OrderPage>;
  /** Aprueba o rechaza el pago de un pedido en revisión; rechazar pide el motivo. */
  abstract review(id: string, approve: boolean, reason: string): Promise<void>;
  abstract cancel(id: string): Promise<void>;
  /** Guarda lo que cuesta el envío, una vez acordado con el cliente. */
  abstract setShipping(id: string, amount: number): Promise<void>;
  /** Una venta en persona, con lo que de verdad se cobró por unidad: crea el pedido aprobado y descuenta existencias. */
  abstract sell(productId: string, size: string, quantity: number, unitPrice: number): Promise<AdminOrder>;
  /** Un enlace al comprobante de pago, que vive en un sitio privado. */
  abstract receiptUrl(path: string): Promise<string>;
  /** Los productos con más «me gusta», hoy y en la semana. */
  abstract popularity(): Promise<Popularity>;
  /** Avisa cuando llega un comprobante o cambia un pedido; devuelve cómo dejar de escuchar. */
  abstract watchReceipts(listener: () => void): () => void;
}
