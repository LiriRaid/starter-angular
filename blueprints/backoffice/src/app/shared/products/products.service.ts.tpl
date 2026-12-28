import { computed, signal } from '@angular/core';

export type OptionKind = 'brand' | 'category' | 'type';

export interface ProductOption {
  readonly id: string;
  readonly kind: OptionKind;
  readonly name: string;
}

/** Una variante (variante, color, capacidad…) y las unidades que quedan de ella. */
export interface ProductSize {
  readonly size: string;
  readonly stock: number;
}

/**
 * Un producto como lo edita el panel. Tiene la misma forma que el producto de la tienda (`StoreProduct`), así la vista
 * previa del ecommerce lo dibuja tal cual.
 */
export interface AdminProduct {
  readonly id: string;
  /** El nombre como dirección (`taza-de-ceramica`). */
  readonly slug?: string;
  readonly name: string;
  readonly description: string;
  readonly price: number;
  readonly brand: string | null;
  readonly category: string | null;
  readonly type: string | null;
  readonly images: readonly string[];
  readonly featured: boolean;
  readonly likes: number;
  readonly createdAt: string;
  readonly sizes: readonly ProductSize[];
  readonly brandId: string | null;
  readonly categoryId: string | null;
  readonly typeId: string | null;
  readonly published: boolean;
}

/** Lo que se envía al guardar; sin `id`, es un producto nuevo. */
export type ProductInput = Pick<AdminProduct, 'name' | 'description' | 'price' | 'brandId' | 'categoryId' | 'typeId' | 'images' | 'published' | 'featured'> & {
  readonly id?: string;
  /** `from` y `was`: el nombre y las unidades que tenía la talla al abrir el editor, para no pisar lo vendido después. */
  readonly sizes: readonly { readonly size: string; readonly stock: number; readonly from?: string; readonly was?: number }[];
};

/** Lo que responde guardar cuando las unidades se movieron mientras se editaba. */
export const STOCK_CHANGED = 'Las unidades cambiaron mientras editabas.';

export interface ProductList {
  readonly products: readonly AdminProduct[];
  readonly options: readonly ProductOption[];
}

/**
 * Los productos del catálogo y sus opciones (marcas, categorías, tipos). El estado vive aquí; lo que cambia entre los
 * datos de ejemplo (`InMemoryProductsService`) y tu API (`HttpProductsService`) son los métodos protegidos. Para tu
 * backend: `{ provide: ProductsService, useClass: HttpProductsService }` en `app.config.ts`.
 */
export abstract class ProductsService {
  private readonly data = signal<ProductList | null>(null);
  readonly products = computed(() => this.data()?.products ?? []);
  readonly options = computed(() => this.data()?.options ?? []);
  readonly loaded = computed(() => this.data() !== null);
  /**
   * Lo publicado, como lo verá la tienda (lo agotado sigue a la vista, marcado). Sin nada publicado, `null` para que la
   * vista previa muestre productos de muestra.
   */
  readonly preview = computed<readonly AdminProduct[] | null>(() => {
    const published = this.products().filter((product) => product.published);
    return published.length ? published : null;
  });

  async load(): Promise<void> {
    this.data.set(await this.fetchList());
  }

  async save(product: ProductInput): Promise<void> {
    await this.put(product);
    await this.refresh();
  }

  /** Guarda sin volver a leer la lista: para subir muchos seguidos; quien lo usa llama a `load` al final. */
  async create(product: ProductInput): Promise<void> {
    await this.put(product);
  }

  async remove(id: string): Promise<void> {
    await this.delete(id);
    await this.refresh();
  }

  async addOption(kind: OptionKind, name: string): Promise<ProductOption> {
    const option = await this.putOption(kind, name.trim());
    await this.refresh();
    return option;
  }

  async removeOption(id: string): Promise<void> {
    await this.deleteOption(id);
    await this.refresh();
  }

  /** Vuelve a leer la lista tras un cambio ya hecho: si no se puede, el cambio sigue hecho y no se informa como fallo. */
  protected async refresh(): Promise<void> {
    await this.load().catch(() => undefined);
  }

  protected abstract fetchList(): Promise<ProductList>;
  protected abstract put(product: ProductInput): Promise<void>;
  protected abstract delete(id: string): Promise<void>;
  protected abstract putOption(kind: OptionKind, name: string): Promise<ProductOption>;
  protected abstract deleteOption(id: string): Promise<void>;
}

/** Las unidades que quedan de un producto, sumando sus variantes. */
export const totalStock = (product: Pick<AdminProduct, 'sizes'>): number => product.sizes.reduce((total, entry) => total + entry.stock, 0);
