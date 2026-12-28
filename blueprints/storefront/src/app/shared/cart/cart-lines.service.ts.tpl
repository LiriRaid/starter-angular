import { DOCUMENT, DestroyRef, Injectable, computed, effect, inject, signal, untracked } from '@angular/core';

import { CartService, parseCartLine, productIdOf } from '@shared/cart/cart.service';
import { CartProductsService, type CartProduct } from '@shared/cart/cart-products.service';
import type { StoreCartItem } from '@shared/store-sections/store-cart-panel';
import { sizePhoto } from '@shared/store-sections/store-products';

/** Las líneas del carrito con su producto, precio y unidades que quedan, como las ven el panel y la confirmación. */
@Injectable({ providedIn: 'root' })
export class CartLinesService {
  private readonly cart = inject(CartService);
  private readonly catalog = inject(CartProductsService);
  /** Lo leído, por cada producto pedido: el que no volvió queda sin valor, porque ya no está disponible. */
  private readonly read = signal<ReadonlyMap<string, CartProduct | undefined> | null>(null);
  private latest = 0;
  readonly failed = signal(false);
  private readonly unread = computed(() => this.cart.lines().some((line) => !this.read()?.has(productIdOf(line.productId))));
  readonly loading = computed(() => !this.failed() && (this.read() === null || this.unread()));

  readonly items = computed<readonly StoreCartItem[]>(() => {
    const products = this.read();
    if (!products || this.unread()) return [];
    return this.cart.lines().map((line) => {
      const { productId, size, quantity } = parseCartLine(line);
      const product = products.get(productId);
      const kept = product?.sizes.find((entry) => entry.size === size);
      const stock = kept?.stock ?? 0;
      const problem = !product || product.price <= 0 || !kept ? 'Ya no está disponible' : stock === 0 ? 'Agotado' : quantity > stock ? `Solo quedan ${stock}` : '';
      return { id: line.productId, size, quantity, name: product?.name ?? 'Producto', image: (product && sizePhoto(product, size)) ?? '', price: product?.price ?? 0, stock, problem };
    });
  });

  readonly total = computed(() => this.items().reduce((sum, item) => sum + (item.stock ? item.price * item.quantity : 0), 0));
  readonly ready = computed(() => this.items().length > 0 && this.items().every((item) => !item.problem));

  constructor() {
    // Algo agregado después de la primera lectura, aquí o en otra pestaña, se vuelve a pedir.
    effect(() => {
      if (this.read() !== null && this.unread()) untracked(() => void this.refresh());
    });
    // Otra persona pudo comprar mientras la pestaña estaba detrás: al volver se releen las unidades.
    const document = inject(DOCUMENT);
    const again = () => {
      if (document.visibilityState === 'visible' && this.read() !== null && this.cart.lines().length) void this.refresh();
    };
    document.addEventListener('visibilitychange', again);
    inject(DestroyRef).onDestroy(() => document.removeEventListener('visibilitychange', again));
  }

  /** Vuelve a leer precios y unidades: cambian mientras el cliente mira. */
  async refresh(): Promise<void> {
    const request = ++this.latest;
    this.failed.set(false);
    const ids = this.cart.lines().map((line) => line.productId);
    try {
      const products = await this.catalog.products(ids);
      if (request !== this.latest) return;
      const found = new Map(products.map((product) => [product.id, product]));
      this.read.set(new Map(ids.map(productIdOf).map((id) => [id, found.get(id)])));
    } catch {
      // Releer lo que ya se ve no lo cambia por un error: si la red falla, se queda como está.
      if (request === this.latest && (this.read() === null || this.unread())) this.failed.set(true);
    }
  }
}
