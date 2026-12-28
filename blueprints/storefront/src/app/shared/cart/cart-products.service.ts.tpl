import { Injectable, inject } from '@angular/core';

import { productIdOf } from '@shared/cart/cart.service';
import { CatalogSource } from '@shared/catalog/catalog.source';

/** Lo que el carrito necesita saber de un producto. */
export interface CartProduct {
  readonly id: string;
  readonly name: string;
  readonly price: number;
  readonly images: readonly string[];
  readonly sizes: readonly { readonly size: string; readonly stock: number }[];
}

/** Los productos de las líneas del carrito, con su precio y sus unidades de ahora: cambian mientras el cliente mira. */
@Injectable({ providedIn: 'root' })
export class CartProductsService {
  private readonly catalog = inject(CatalogSource);

  /** Los productos publicados de esas líneas. */
  async products(lineIds: readonly string[]): Promise<readonly CartProduct[]> {
    const ids = [...new Set(lineIds.map(productIdOf))];
    if (!ids.length) return [];
    return this.catalog.cartProducts(ids).catch(() => {
      throw new Error('No se pudo leer el carrito. Revisa tu conexión e inténtalo de nuevo.');
    });
  }
}
