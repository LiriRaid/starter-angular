import { Injectable } from '@angular/core';

import type { CartProduct } from '@shared/cart/cart-products.service';
import { clone, sampleDelay } from '@shared/data/sample-delay';
import { searchProducts, type ProductPage, type ProductQuery, type StoreProduct } from '@shared/store-sections/store-products';
import { CatalogSource } from './catalog.source';
import { sampleProducts } from './sample-products';

/**
 * El catálogo de ejemplo: filtra y pagina como lo haría tu API, cuenta los «me gusta» y descuenta las unidades de lo que
 * se pide (`takeStock`), así el carrito avisa cuando ya no quedan. Vive en la memoria de la página: recargar lo deja como
 * al principio.
 */
@Injectable()
export class InMemoryCatalogSource extends CatalogSource {
  private catalog = sampleProducts();

  override async products(): Promise<readonly StoreProduct[]> {
    await sampleDelay(120);
    return clone(this.catalog);
  }

  override async search(query: ProductQuery): Promise<ProductPage> {
    await sampleDelay();
    return clone(searchProducts(this.catalog, query));
  }

  override async product(address: string): Promise<StoreProduct | null> {
    await sampleDelay();
    return clone(this.catalog.find((product) => product.slug === address || product.id === address) ?? null);
  }

  override async cartProducts(ids: readonly string[]): Promise<readonly CartProduct[]> {
    await sampleDelay(200);
    return this.catalog
      .filter((product) => ids.includes(product.id))
      .map(({ id, name, price, images, sizes }) => clone({ id, name, price, images, sizes }));
  }

  override async like(productId: string, liked: boolean): Promise<number | null> {
    await sampleDelay(200);
    const product = this.catalog.find((each) => each.id === productId);
    if (!product) return null;
    const likes = Math.max(0, product.likes + (liked ? 1 : -1));
    this.catalog = this.catalog.map((each) => (each === product ? { ...each, likes } : each));
    return likes;
  }

  /**
   * Aparta las unidades de un pedido; si alguna variante no alcanza, no aparta nada y dice cuál. Tu backend lo hace en la
   * misma operación que guarda el pedido.
   */
  takeStock(lines: readonly { readonly productId: string; readonly size: string; readonly quantity: number }[]): string | null {
    for (const line of lines) {
      const product = this.catalog.find((each) => each.id === line.productId);
      const stock = product?.sizes.find((entry) => entry.size === line.size)?.stock ?? 0;
      if (!product) return 'Uno de los productos ya no está disponible. Revisa tu carrito.';
      if (stock < line.quantity) return 'No quedan suficientes unidades de un producto. Revisa tu carrito.';
    }
    this.catalog = this.catalog.map((product) => ({
      ...product,
      sizes: product.sizes.map((entry) => {
        const taken = lines.filter((line) => line.productId === product.id && line.size === entry.size).reduce((sum, line) => sum + line.quantity, 0);
        return taken ? { ...entry, stock: entry.stock - taken } : entry;
      }),
    }));
    return null;
  }

  /** Devuelve las unidades de un pedido cancelado. */
  returnStock(lines: readonly { readonly productId: string | null; readonly size: string; readonly quantity: number }[]): void {
    this.catalog = this.catalog.map((product) => ({
      ...product,
      sizes: product.sizes.map((entry) => {
        const back = lines.filter((line) => line.productId === product.id && line.size === entry.size).reduce((sum, line) => sum + line.quantity, 0);
        return back ? { ...entry, stock: entry.stock + back } : entry;
      }),
    }));
  }
}
