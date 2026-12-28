import { Injectable, inject } from '@angular/core';

import { AccountService } from '@shared/account/account.service';
import { parseCartLine, type CartLine } from '@shared/cart/cart.service';
import { CatalogSource } from '@shared/catalog/catalog.source';
import { InMemoryCatalogSource } from '@shared/catalog/in-memory-catalog.source';
import { clone, sampleDelay, sampleId } from '@shared/data/sample-delay';
import { sizePhoto } from '@shared/store-sections/store-products';
import { SITE_NAME } from '@shared/storefront/store-site';
import { OrdersService, type AccountHint, type BankAccount, type DeliveryDetails, type Order, type SavedAddress } from './orders.service';

/** Donde los pedidos de ejemplo se recuerdan mientras dure la pestaña. */
const STORAGE_KEY = '__PROJECT_NAME__:sample-orders';
const MAX_ADDRESSES = 10;
/** Cuánto tarda la tienda de ejemplo en revisar un comprobante. */
const REVIEW_MS = 6000;
/** Cuánto tiene para pagar un pedido antes de que se cancele solo. */
const PAY_WITHIN_MS = 24 * 60 * 60 * 1000;
const BANK_ACCOUNTS: readonly BankAccount[] = [{ bank: 'Banco de ejemplo', kind: 'Cuenta de ahorro', number: '0000-0000-0000', holder: SITE_NAME }];

interface Saved {
  readonly orders: readonly Order[];
  readonly addresses: readonly SavedAddress[];
}

/**
 * Los pedidos de ejemplo: confirmar el carrito aparta las unidades del catálogo de ejemplo, el comprobante se ve al
 * momento y la tienda lo aprueba sola a los pocos segundos (llega por `watch`, como un aviso de tu backend). Cancelar
 * devuelve las unidades. Conecta tus pedidos con `HttpOrdersService` (o el tuyo) en `data.providers.ts`.
 */
@Injectable()
export class InMemoryOrdersService extends OrdersService {
  private readonly account = inject(AccountService);
  private readonly catalog = inject(CatalogSource);
  private readonly listeners = new Set<() => void>();
  private readonly receipts = new Map<string, string>();
  private saved: Saved = this.restore();

  override async hint(): Promise<AccountHint> {
    await sampleDelay(150);
    return { orders: this.saved.orders.length, profile: this.saved.addresses.length > 0, addresses: this.saved.addresses.length };
  }

  override async addresses(): Promise<readonly SavedAddress[]> {
    await sampleDelay();
    return clone(this.saved.addresses);
  }

  override async saveAddress(details: DeliveryDetails, id: string | null): Promise<readonly SavedAddress[]> {
    await sampleDelay();
    const { addresses } = this.saved;
    if (!id && addresses.length >= MAX_ADDRESSES) throw new Error(`Puedes guardar hasta ${MAX_ADDRESSES} direcciones.`);
    const next = id
      ? addresses.map((address) => (address.id === id ? { ...address, ...details } : address))
      : [...addresses, { ...details, id: sampleId('dir'), isDefault: addresses.length === 0 }];
    return this.keep({ addresses: next }).addresses;
  }

  override async setDefaultAddress(id: string): Promise<readonly SavedAddress[]> {
    await sampleDelay();
    return this.keep({ addresses: this.saved.addresses.map((address) => ({ ...address, isDefault: address.id === id })) }).addresses;
  }

  override async deleteAddress(id: string): Promise<readonly SavedAddress[]> {
    await sampleDelay();
    const rest = this.saved.addresses.filter((address) => address.id !== id);
    // Si se borra la predeterminada, la primera que queda pasa a serlo.
    const withDefault = rest.some((address) => address.isDefault) ? rest : rest.map((address, index) => ({ ...address, isDefault: index === 0 }));
    return this.keep({ addresses: withDefault }).addresses;
  }

  override async profile(): Promise<DeliveryDetails | null> {
    await sampleDelay(150);
    const address = this.saved.addresses.find((each) => each.isDefault);
    if (!address) return null;
    const { name, phone, region, city, address: street } = address;
    return { name, phone, region, city, address: street };
  }

  override async place(details: DeliveryDetails, lines: readonly CartLine[]): Promise<Order> {
    await sampleDelay(500);
    const customer = this.account.customer();
    if (!customer) throw new Error('Entra a tu cuenta para continuar.');
    const parsed = lines.map(parseCartLine);
    const products = await this.catalog.cartProducts(parsed.map((line) => line.productId));
    const items = parsed.map((line) => {
      const product = products.find((each) => each.id === line.productId);
      if (!product) throw new Error('Uno de los productos ya no está disponible. Revisa tu carrito.');
      return { productId: product.id, name: product.name, size: line.size, image: sizePhoto(product, line.size) ?? '', unitPrice: product.price, quantity: line.quantity };
    });
    const refused = this.catalog instanceof InMemoryCatalogSource ? this.catalog.takeStock(parsed) : null;
    if (refused) throw new Error(refused);
    const now = Date.now();
    const order: Order = {
      ...details,
      id: sampleId('pedido'),
      number: 1001 + this.saved.orders.length,
      status: 'pending',
      total: items.reduce((sum, item) => sum + item.unitPrice * item.quantity, 0),
      shippingCost: null,
      email: customer.email,
      createdAt: new Date(now).toISOString(),
      expiresAt: new Date(now + PAY_WITHIN_MS).toISOString(),
      receiptPath: null,
      rejectionReason: null,
      cancelReason: null,
      items,
    };
    // La primera vez, los datos de entrega quedan guardados como su dirección.
    const addresses = this.saved.addresses.length ? this.saved.addresses : [{ ...details, id: sampleId('dir'), isDefault: true }];
    this.keep({ orders: [order, ...this.saved.orders], addresses });
    return clone(order);
  }

  override async mine(): Promise<{ readonly orders: readonly Order[]; readonly bankAccounts: readonly BankAccount[] }> {
    await sampleDelay();
    return { orders: clone(this.saved.orders), bankAccounts: BANK_ACCOUNTS };
  }

  override async cancel(orderId: string): Promise<Order> {
    await sampleDelay();
    const order = this.find(orderId);
    if (order.status !== 'pending' && order.status !== 'review') throw new Error('Eso ya cambió. Vuelve a cargar la página.');
    if (this.catalog instanceof InMemoryCatalogSource) this.catalog.returnStock(order.items);
    return this.change(orderId, { status: 'cancelled', cancelReason: 'customer', expiresAt: null });
  }

  override async receiptUrl(path: string): Promise<string> {
    const url = this.receipts.get(path);
    if (!url) throw new Error('No se pudo abrir tu comprobante.');
    return url;
  }

  override watch(listener: () => void): () => void {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  }

  protected override async sendReceipt(orderId: string, file: File): Promise<Order> {
    await sampleDelay(600);
    if (this.find(orderId).status !== 'pending') throw new Error('Eso ya cambió. Vuelve a cargar la página.');
    const path = `${orderId}/${sampleId('comprobante')}`;
    this.receipts.set(path, URL.createObjectURL(file));
    const order = this.change(orderId, { status: 'review', receiptPath: path, expiresAt: null });
    // La tienda de ejemplo revisa el comprobante y lo aprueba; tu backend avisaría igual cuando el equipo lo apruebe.
    setTimeout(() => {
      if (this.saved.orders.some((each) => each.id === orderId && each.status === 'review')) {
        this.change(orderId, { status: 'approved' });
        for (const listener of this.listeners) listener();
      }
    }, REVIEW_MS);
    return order;
  }

  private find(orderId: string): Order {
    const order = this.saved.orders.find((each) => each.id === orderId);
    if (!order) throw new Error('Eso ya cambió. Vuelve a cargar la página.');
    return order;
  }

  private change(orderId: string, changes: Partial<Order>): Order {
    const orders = this.saved.orders.map((order) => (order.id === orderId ? { ...order, ...changes } : order));
    this.keep({ orders });
    return clone(this.find(orderId));
  }

  private keep(changes: Partial<Saved>): Saved {
    this.saved = { ...this.saved, ...changes };
    try {
      sessionStorage.setItem(STORAGE_KEY, JSON.stringify(this.saved));
    } catch {
      // Sin almacenamiento los pedidos duran lo que la página.
    }
    return this.saved;
  }

  private restore(): Saved {
    try {
      const stored = JSON.parse(sessionStorage.getItem(STORAGE_KEY) ?? 'null') as Saved | null;
      if (stored && Array.isArray(stored.orders) && Array.isArray(stored.addresses)) return stored;
    } catch {
      // Lo guardado no se puede leer: se empieza de cero.
    }
    return { orders: [], addresses: [] };
  }
}
