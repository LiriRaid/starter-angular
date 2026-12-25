import { Injectable } from '@angular/core';

import type { ProductFilters, ProductPage } from './store-products';

/** Dónde iba quien mira la Tienda. */
export interface ShopVisit {
  readonly filters: ProductFilters;
  readonly page: number;
  /** Lo que se veía, para pintarlo al volver sin pasar por el skeleton. */
  readonly result: ProductPage | null;
  /** El producto que se tocó, para dejarla a la vista. */
  readonly product?: string;
}

/**
 * La Tienda se acuerda mientras se va de ella a un producto y se vuelve. Solo en memoria: recargar empieza de nuevo, y quien
 * navega decide cuándo olvidar.
 */
@Injectable({ providedIn: 'root' })
export class StoreShopMemory {
  private readonly visits = new Map<string, ShopVisit>();

  recall(section: string): ShopVisit | undefined {
    return this.visits.get(section);
  }

  keep(section: string, visit: ShopVisit): void {
    this.visits.set(section, visit);
  }

  forget(): void {
    this.visits.clear();
  }
}
