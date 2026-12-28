import { DOCUMENT, Injectable, PLATFORM_ID, TransferState, afterNextRender, inject, makeStateKey, signal, type StateKey } from '@angular/core';
import { isPlatformBrowser, isPlatformServer } from '@angular/common';

import { AlertService } from '@shared/services/alert.service';
import type { ProductPage, ProductQuery, StoreProduct } from '@shared/store-sections/store-products';
import { CatalogSource } from './catalog.source';

const PRODUCTS_KEY = makeStateKey<readonly StoreProduct[]>('store-products');
/** El producto que el servidor ya leyó, con lo que se le pidió por nombre. */
const productKeyOf = (address: string) => makeStateKey<StoreProduct | null>(`store-product-${address}`);
/** La página de la tienda que el servidor ya buscó. */
const pageKey = (query: ProductQuery) => makeStateKey<ProductPage>(`store-shop:${JSON.stringify(query)}`);
/** Donde el navegador recuerda los productos que este visitante marcó con «me gusta». */
export const LIKES_STORAGE_KEY = '__PROJECT_NAME__:likes';
/** El identificador al azar de este navegador: tu backend cuenta un «me gusta» por navegador y producto al día. */
export const VISITOR_STORAGE_KEY = '__PROJECT_NAME__:visitor';
const PRODUCT_ID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;
const VISITOR = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/;
/** Lo que puede ser la dirección de un producto; lo demás no se le pregunta al catálogo. */
const SLUG = /^[a-z0-9]+(-[a-z0-9]+)*$/;

/**
 * Los productos publicados y los «me gusta» del visitante. El servidor lee una vez los que muestran las secciones (los más
 * nuevos y los destacados) y la página de la Tienda que toque, y los deja en la página (`TransferState`). La Tienda pide al
 * servidor cada página filtrada. Si no se pueden leer, la lista queda vacía. Los productos salen de `CatalogSource`.
 */
@Injectable({ providedIn: 'root' })
export class CatalogService {
  private readonly source = inject(CatalogSource);
  private readonly transfer = inject(TransferState);
  private readonly document = inject(DOCUMENT);
  private readonly alerts = inject(AlertService);
  private readonly platform = inject(PLATFORM_ID);

  private readonly items = signal<readonly StoreProduct[]>([]);
  readonly products = this.items.asReadonly();
  private readonly likedIds = signal<ReadonlySet<string>>(new Set());
  readonly liked = this.likedIds.asReadonly();

  constructor() {
    // Lo guardado se lee después de hidratar: lo primero que se pinta es lo mismo que mandó el servidor.
    if (isPlatformBrowser(this.platform)) afterNextRender(() => this.likedIds.set(this.stored()));
  }

  async load(): Promise<void> {
    const handed = this.transfer.get(PRODUCTS_KEY, null);
    if (handed) {
      this.items.set(handed);
      this.remember(handed);
      return;
    }
    try {
      const data = await this.source.products();
      if (!Array.isArray(data)) return;
      this.items.set(data);
      this.remember(data);
      if (isPlatformServer(this.platform)) this.transfer.set(PRODUCTS_KEY, data);
    } catch {
      // Sin catálogo la tienda sigue: las secciones de productos dicen que pronto los habrá.
    }
  }

  /** Las páginas que mandó el servidor y ya se entregaron. */
  private readonly used = new Set<StateKey<ProductPage>>();

  /** La página que mandó el servidor, para pintarla sin esperar. */
  cached(query: ProductQuery): ProductPage | undefined {
    return this.transfer.get(pageKey(query), null) ?? undefined;
  }

  /** Una página filtrada de la tienda. La que mandó el servidor vale una vez: al pedir otra, o la misma de nuevo, ya es vieja. */
  async search(query: ProductQuery): Promise<ProductPage> {
    const key = pageKey(query);
    if (!isPlatformServer(this.platform)) {
      for (const other of this.used) if (other !== key) this.forget(other);
      const handed = this.cached(query);
      if (handed && !this.used.has(key)) {
        this.used.add(key);
        this.remember(handed.items);
        return handed;
      }
      if (handed) this.forget(key);
    }
    const data = await this.source.search(query).catch(() => {
      throw new Error('No se pudieron leer los productos.');
    });
    if (isPlatformServer(this.platform)) this.transfer.set(key, data);
    this.remember(data.items ?? []);
    this.recount(data.items ?? []);
    return data;
  }

  private readonly handedProducts = new Set<string>();

  /** Los productos que ya se enseñaron en alguna lista, por su dirección y por su id. */
  private readonly seen = new Map<string, StoreProduct>();

  private remember(products: readonly StoreProduct[]): void {
    for (const product of products) {
      this.seen.set(product.id, product);
      if (product.slug) this.seen.set(product.slug, product);
      // Lo que una lista enseña después de entregado lo del servidor es más nuevo.
      for (const address of [product.id, product.slug]) if (address && this.handedProducts.has(address)) this.transfer.remove(productKeyOf(address));
    }
  }

  /** Lo que ya se sabe de un producto (lo mandó el servidor o salió en una lista), para pintarlo sin esperar. */
  cachedProduct(address: string): StoreProduct | null | undefined {
    const key = productKeyOf(address);
    return this.transfer.hasKey(key) ? this.transfer.get(key, null) : this.seen.get(address);
  }

  /** Un producto publicado por su dirección (o su id, como los enlaces viejos), o `null` si no está. El que mandó el servidor se entrega una vez. */
  async product(address: string): Promise<StoreProduct | null> {
    if (address.length > 140 || !(SLUG.test(address) || PRODUCT_ID.test(address))) return null;
    const key = productKeyOf(address);
    if (!isPlatformServer(this.platform) && this.transfer.hasKey(key)) {
      // Lo del servidor vale una vez: pedida otra vez, ya es viejo.
      if (!this.handedProducts.has(address)) {
        this.handedProducts.add(address);
        return this.transfer.get(key, null);
      }
      this.transfer.remove(key);
    }
    const found = await this.source.product(address).catch(() => {
      throw new Error('No se pudo leer el producto.');
    });
    if (isPlatformServer(this.platform)) this.transfer.set(key, found);
    if (found) this.recount([found]);
    return found;
  }

  private forget(key: StateKey<ProductPage>): void {
    this.transfer.remove(key);
    this.used.delete(key);
  }

  private readonly shifted = signal<Readonly<Record<string, number>>>({});
  /** Lo que este visitante cambió en cada contador desde que leyó los productos. */
  readonly likeShift = this.shifted.asReadonly();

  private readonly counted = signal<Readonly<Record<string, number>>>({});
  /** El total que respondió el catálogo para cada producto que este visitante marcó o desmarcó. */
  readonly likeTotals = this.counted.asReadonly();
  /** El último toque de cada producto: una respuesta anterior ya no vale. */
  private readonly touches = new Map<string, number>();

  /** Una lectura nueva del catálogo pone al día los totales que ya se tenían. */
  private recount(products: readonly StoreProduct[]): void {
    const known = products.filter((product) => product.id in this.counted());
    if (known.length) this.counted.update((all) => ({ ...all, ...Object.fromEntries(known.map((product) => [product.id, product.likes ?? 0])) }));
  }

  /** Marca o desmarca un producto en este navegador y lo cuenta en el catálogo. */
  async toggleLike(id: string): Promise<void> {
    const liked = !this.likedIds().has(id);
    this.likedIds.update((current) => new Set(liked ? [...current, id] : [...current].filter((other) => other !== id)));
    this.shifted.update((all) => ({ ...all, [id]: (all[id] ?? 0) + (liked ? 1 : -1) }));
    this.alerts.showSuccess(liked ? 'Guardado en tus favoritos' : 'Quitado de tus favoritos', 'Queda en este navegador.');
    try {
      this.document.defaultView?.localStorage.setItem(LIKES_STORAGE_KEY, JSON.stringify([...this.likedIds()]));
    } catch {
      // El navegador no deja guardar: la marca dura lo que la página.
    }
    const touch = (this.touches.get(id) ?? 0) + 1;
    this.touches.set(id, touch);
    let total: unknown;
    try {
      total = await this.source.like(id, liked, this.visitor());
    } catch {
      // Sin respuesta el número vuelve a como estaba; la marca del visitante no se pierde.
    }
    if (this.touches.get(id) !== touch) return;
    if (typeof total === 'number') this.counted.update((all) => ({ ...all, [id]: total }));
    this.shifted.update((all) => ({ ...all, [id]: 0 }));
  }

  private unsaved = '';

  private visitor(): string {
    try {
      const storage = this.document.defaultView?.localStorage;
      const saved = storage?.getItem(VISITOR_STORAGE_KEY);
      if (saved && VISITOR.test(saved)) return saved;
      const created = crypto.randomUUID();
      storage?.setItem(VISITOR_STORAGE_KEY, created);
      return created;
    } catch {
      // Sin almacenamiento, el identificador dura lo que la página.
      return (this.unsaved ||= crypto.randomUUID());
    }
  }

  private stored(): ReadonlySet<string> {
    try {
      const value: unknown = JSON.parse(this.document.defaultView?.localStorage.getItem(LIKES_STORAGE_KEY) ?? '[]');
      return new Set(Array.isArray(value) ? value.filter((id): id is string => typeof id === 'string').slice(0, 500) : []);
    } catch {
      return new Set();
    }
  }
}
