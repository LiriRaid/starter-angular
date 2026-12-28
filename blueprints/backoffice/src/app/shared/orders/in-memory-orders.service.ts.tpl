import { Injectable, inject } from '@angular/core';

import { sampleImage } from '@shared/data/sample-image';
import { ago, clone, sampleDelay, sampleId } from '@shared/data/sample-delay';
import { InMemoryProductsService } from '@shared/products/in-memory-products.service';
import { ORDERS_PAGE_SIZE, OrdersService, type AdminOrder, type OrderItem, type OrderPage, type OrderStatus, type OrdersSummary, type Popularity } from './orders.service';

const PEOPLE = [
  ['Ana López', 'ana.lopez@ejemplo.com'],
  ['Carlos Méndez', 'carlos.mendez@ejemplo.com'],
  ['Lucía Herrera', 'lucia.herrera@ejemplo.com'],
  ['Mateo Ríos', 'mateo.rios@ejemplo.com'],
  ['Valeria Torres', 'valeria.torres@ejemplo.com'],
  ['Diego Castillo', 'diego.castillo@ejemplo.com'],
] as const;
const PLACES = [
  ['Centro', 'Ciudad Norte', 'Calle 1 #23, frente al parque'],
  ['Sur', 'Valle Alto', 'Avenida Principal 450, casa azul'],
  ['Oeste', 'Puerto Azul', 'Residencial Las Flores, bloque B'],
] as const;
const ITEMS: readonly OrderItem[] = [
  { name: 'Taza de cerámica', size: 'Única', image: sampleImage(0, 'Taza'), unitPrice: 12, quantity: 2 },
  { name: 'Lámpara de escritorio', size: 'Blanca', image: sampleImage(45, 'Lámpara'), unitPrice: 45, quantity: 1 },
  { name: 'Auriculares inalámbricos', size: 'Única', image: sampleImage(90, 'Auriculares'), unitPrice: 79, quantity: 1 },
  { name: 'Mochila urbana', size: '20 L', image: sampleImage(135, 'Mochila'), unitPrice: 54, quantity: 1 },
  { name: 'Botella térmica', size: '750 ml', image: sampleImage(180, 'Botella'), unitPrice: 22, quantity: 3 },
];
const STATUSES: readonly OrderStatus[] = ['review', 'review', 'pending', 'approved', 'approved', 'approved', 'rejected', 'cancelled', 'pending', 'approved', 'review', 'approved'];

const total = (items: readonly OrderItem[]): number => items.reduce((sum, item) => sum + item.unitPrice * item.quantity, 0);

function sample(): AdminOrder[] {
  return Array.from({ length: 26 }, (_, index): AdminOrder => {
    const status = STATUSES[index % STATUSES.length]!;
    const [name, email] = PEOPLE[index % PEOPLE.length]!;
    const [region, city, address] = PLACES[index % PLACES.length]!;
    const items = [ITEMS[index % ITEMS.length]!, ...(index % 3 === 0 ? [ITEMS[(index + 2) % ITEMS.length]!] : [])];
    const minutes = 25 + index * 190;
    const paid = status === 'review' || status === 'approved' || status === 'rejected';
    return {
      id: `o-${index + 1}`,
      number: 1050 - index,
      status,
      channel: index % 7 === 5 ? 'store' : 'web',
      total: total(items),
      shippingCost: status === 'approved' && index % 2 === 0 ? 5 : null,
      email,
      name,
      phone: `+1 555 01${String(10 + index).padStart(2, '0')}`,
      region,
      city,
      address,
      createdAt: ago(minutes),
      expiresAt: status === 'pending' ? new Date(Date.now() + 24 * 3_600_000).toISOString() : null,
      receiptPath: paid ? `receipts/o-${index + 1}.jpg` : null,
      receiptUploadedAt: paid ? ago(minutes - 10) : null,
      rejectionReason: status === 'rejected' ? 'El comprobante no corresponde al total del pedido.' : null,
      cancelReason: status === 'cancelled' ? 'customer' : null,
      items,
    };
  });
}

/**
 * Los pedidos de ejemplo, en memoria: aprobar, rechazar, cancelar, el envío y la venta en tienda cambian la lista, los
 * contadores y las notificaciones hasta recargar. Reemplázalo por `HttpOrdersService` cuando tengas tu API.
 */
@Injectable()
export class InMemoryOrdersService extends OrdersService {
  private readonly products = inject(InMemoryProductsService, { optional: true });
  private orders = sample();
  private readonly listeners = new Set<() => void>();

  override async list(status: OrderStatus | '', page: number, size = ORDERS_PAGE_SIZE): Promise<OrderPage> {
    await sampleDelay();
    const matching = status ? this.orders.filter((order) => order.status === status) : this.orders;
    return clone({
      items: matching.slice(page * size, (page + 1) * size),
      total: matching.length,
      inReview: this.orders.filter((order) => order.status === 'review').length,
      summary: this.summary(),
    });
  }

  override async review(id: string, approve: boolean, reason: string): Promise<void> {
    await sampleDelay(200);
    this.change(id, ['review'], (order) => ({ ...order, status: approve ? 'approved' : 'rejected', rejectionReason: approve ? null : reason.trim() || 'Sin motivo' }));
  }

  override async cancel(id: string): Promise<void> {
    await sampleDelay(200);
    this.change(id, ['pending', 'review'], (order) => ({ ...order, status: 'cancelled', cancelReason: 'admin' }));
  }

  override async setShipping(id: string, amount: number): Promise<void> {
    await sampleDelay(200);
    this.change(id, ['pending', 'review', 'approved'], (order) => ({ ...order, shippingCost: amount }));
  }

  override async sell(productId: string, size: string, quantity: number, unitPrice: number): Promise<AdminOrder> {
    await sampleDelay(200);
    const product = this.products ? await this.products.takeStock(productId, size, quantity) : null;
    const order: AdminOrder = {
      id: sampleId('o'),
      number: Math.max(...this.orders.map((each) => each.number)) + 1,
      status: 'approved',
      channel: 'store',
      total: unitPrice * quantity,
      shippingCost: null,
      email: '',
      name: 'Venta en tienda',
      phone: '',
      region: '',
      city: '',
      address: '',
      createdAt: new Date().toISOString(),
      expiresAt: null,
      receiptPath: null,
      receiptUploadedAt: null,
      rejectionReason: null,
      cancelReason: null,
      items: [{ name: product?.name ?? 'Producto', size, image: product?.images[0] ?? '', unitPrice, quantity }],
    };
    this.orders = [order, ...this.orders];
    this.notify();
    return clone(order);
  }

  override async receiptUrl(): Promise<string> {
    await sampleDelay(150);
    return sampleImage(210, 'Comprobante de pago');
  }

  override async popularity(): Promise<Popularity> {
    await sampleDelay();
    const liked = ITEMS.map((item, index) => ({ productId: `p-${index + 1}`, name: item.name, image: item.image, likes: 18 - index * 3 }));
    return { today: liked.slice(0, 3).map((item) => ({ ...item, likes: Math.ceil(item.likes / 4) })), week: liked };
  }

  override watchReceipts(listener: () => void): () => void {
    this.listeners.add(listener);
    return () => void this.listeners.delete(listener);
  }

  private change(id: string, from: readonly OrderStatus[], update: (order: AdminOrder) => AdminOrder): void {
    const order = this.orders.find((each) => each.id === id);
    if (!order || !from.includes(order.status)) throw new Error('Ese pedido ya cambió. Actualizamos la lista.');
    this.orders = this.orders.map((each) => (each.id === id ? update(each) : each));
    this.notify();
  }

  private notify(): void {
    for (const listener of this.listeners) listener();
  }

  private summary(): OrdersSummary {
    const count = (status: OrderStatus) => this.orders.filter((order) => order.status === status);
    const amount = (orders: readonly AdminOrder[]) => orders.reduce((sum, order) => sum + order.total, 0);
    return {
      review: count('review').length,
      pending: count('pending').length,
      approved: count('approved').length,
      rejected: count('rejected').length,
      cancelled: count('cancelled').length,
      reviewAmount: amount(count('review')),
      approvedAmount: amount(count('approved')),
    };
  }
}
