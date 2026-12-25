import type { CartProduct } from '@shared/cart/cart-products.service';
import type { ProductPage, ProductQuery, StoreProduct } from '@shared/store-sections/store-products';

/**
 * De dónde salen los productos publicados. Mientras no conectas tu API, el catálogo de ejemplo
 * (`InMemoryCatalogSource`), que filtra, pagina, cuenta los «me gusta» y descuenta existencias al pedir; con ella,
 * `HttpCatalogSource`. Se elige en `data.providers.ts`. Precio y existencias los decide siempre tu backend.
 */
export abstract class CatalogSource {
  /** Los que dibujan las secciones de la portada: los más nuevos y los destacados. */
  abstract products(): Promise<readonly StoreProduct[]>;
  /** Una página filtrada de la tienda. Si falla, rechaza. */
  abstract search(query: ProductQuery): Promise<ProductPage>;
  /** Un producto por su dirección (o su id), o `null` si no está publicado. */
  abstract product(address: string): Promise<StoreProduct | null>;
  /** Precio, fotos y existencias al momento de las líneas del carrito. */
  abstract cartProducts(ids: readonly string[]): Promise<readonly CartProduct[]>;
  /** Cuenta o descuenta un «me gusta» de este navegador; devuelve el total, o `null` si no lo sabe. */
  abstract like(productId: string, liked: boolean, visitor: string): Promise<number | null>;
}
