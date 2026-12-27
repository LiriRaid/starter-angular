import { InjectionToken, signal, type Signal } from '@angular/core';

/** Una variante y las unidades que quedan de ella. */
interface ProductSize {
  readonly size: string;
  readonly stock: number;
}

/** Un producto como lo dibuja la tienda. */
export interface StoreProduct {
  readonly id: string;
  /** El nombre como dirección (`vestido-rojo`); los productos de muestra no lo tienen. */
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
}

/**
 * Los productos publicados. `null` es que no hay catálogo conectado (la vista previa del backoffice sin productos): las
 * secciones dibujan entonces productos de muestra. La tienda da la lista real, vacía si no hay ninguno: nunca muestras.
 */
export const STORE_PRODUCTS = new InjectionToken<Signal<readonly StoreProduct[] | null>>('STORE_PRODUCTS', {
  providedIn: 'root',
  factory: () => signal(null),
});

/** Agrega al carrito unidades de una variante. La vista previa no tiene carrito. */
export const STORE_CART_ADD = new InjectionToken<(productId: string, size: string, quantity: number) => void>('STORE_CART_ADD', {
  providedIn: 'root',
  factory: () => () => undefined,
});

/** Los «me gusta» de este visitante. La vista previa no los guarda. */
export interface StoreLikes {
  readonly liked: Signal<ReadonlySet<string>>;
  toggle(productId: string): void;
  /** Lo que este visitante sumó o quitó desde que se leyeron los productos, para que su corazón se note al momento. */
  readonly shift?: Signal<Readonly<Record<string, number>>>;
  /** El total que respondió el catálogo para lo que este visitante marcó: manda sobre el que traía el producto. */
  readonly totals?: Signal<Readonly<Record<string, number>>>;
}

/** Cuántos «me gusta» enseña un producto. */
export const likeCount = (product: { readonly id: string; readonly likes?: number }, likes: StoreLikes): number => {
  const counted = likes.totals?.()[product.id] ?? product.likes ?? 0;
  // Un corazón lleno nunca sale sin número, aunque la página guardada sea de antes de marcarlo.
  return Math.max(likes.liked().has(product.id) ? 1 : 0, counted + (likes.shift?.()[product.id] ?? 0));
};
/** La primera foto va con la primera variante, la segunda con la segunda; sin foto en su posición, la principal. */
export const sizePhoto = (product: { readonly images: readonly string[]; readonly sizes: readonly { readonly size: string }[] }, size: string): string | undefined =>
  product.images[product.sizes.findIndex((entry) => entry.size === size)] ?? product.images[0];

/** Con qué se nombra un producto en su dirección: su nombre y, sin él, su id. */
export const productKey = (product: { readonly id: string; readonly slug?: string }): string => product.slug || product.id;

/** A dónde lleva una tarjeta: la tienda cambia de página; la vista previa que navega abre la ficha dentro de ella. */
export interface StoreProductLink {
  href(key: string): string;
  open(key: string): void;
}
export const STORE_PRODUCT_LINK = new InjectionToken<StoreProductLink>('STORE_PRODUCT_LINK');

export const STORE_LIKES = new InjectionToken<StoreLikes>('STORE_LIKES', {
  providedIn: 'root',
  factory: () => {
    const liked = signal<ReadonlySet<string>>(new Set());
    const shift = signal<Readonly<Record<string, number>>>({});
    return {
      liked,
      shift,
      toggle: (id) => {
        const on = !liked().has(id);
        liked.update((current) => new Set(on ? [...current, id] : [...current].filter((other) => other !== id)));
        shift.update((all) => ({ ...all, [id]: (all[id] ?? 0) + (on ? 1 : -1) }));
      },
    };
  },
});

/** Lo que el visitante elige para filtrar la tienda; vacío es «todos». */
export interface ProductFilters {
  readonly text: string;
  readonly category: string;
  readonly type: string;
  readonly brand: string;
  readonly size: string;
}
export const NO_FILTERS: ProductFilters = { text: '', category: '', type: '', brand: '', size: '' };

/** Sin distinguir mayúsculas ni tildes. */
const plain = (value: string): string => value.normalize('NFD').replace(/\p{Diacritic}/gu, '').toLowerCase();

export function filterProducts(products: readonly StoreProduct[], filters: ProductFilters): readonly StoreProduct[] {
  const text = plain(filters.text.trim());
  return products.filter(
    (product) =>
      (!filters.category || product.category === filters.category) &&
      (!filters.type || product.type === filters.type) &&
      (!filters.brand || product.brand === filters.brand) &&
      (!filters.size || product.sizes.some((entry) => entry.size === filters.size && entry.stock > 0)) &&
      (!text || [product.name, product.brand, product.category, product.type].some((value) => value && plain(value).includes(text))),
  );
}

/** Una página de la tienda: lo que se busca y cuál se pide, desde 0. */
export interface ProductQuery extends ProductFilters {
  readonly page: number;
  readonly pageSize: number;
}

/** Lo que se puede elegir en cada filtro, sacado de todo lo publicado y no de la página que se ve. */
type ProductOptions = Readonly<Record<Exclude<keyof ProductFilters, 'text'>, readonly string[]>>;

export interface ProductPage {
  readonly items: readonly StoreProduct[];
  /** Los que cumplen los filtros, en todas las páginas. */
  readonly total: number;
  readonly options: ProductOptions;
}

/** La búsqueda de la tienda, que pagina y filtra en el servidor. */
export interface ProductSearch {
  /** La página que ya se tiene, para pintarla sin esperar (la que mandó el servidor). */
  cached(query: ProductQuery): ProductPage | undefined;
  fetch(query: ProductQuery): Promise<ProductPage>;
}
/** `null` es que no hay servidor que busque (la vista previa): la sección busca en `STORE_PRODUCTS`. */
export const STORE_PRODUCT_SEARCH = new InjectionToken<ProductSearch | null>('STORE_PRODUCT_SEARCH', {
  providedIn: 'root',
  factory: () => null,
});

const LETTER_SIZES = ['XXS', 'XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL'];

/** Primero las variantes de letra, luego las de número y al final las demás. */
function sizeRank(size: string): readonly [kind: number, place: number] {
  const name = size.trim().toUpperCase().replace(/^2XL$/, 'XXL').replace(/^3XL$/, 'XXXL');
  const letter = LETTER_SIZES.indexOf(name);
  if (letter >= 0) return [0, letter];
  return Number.isFinite(Number(name)) ? [1, Number(name)] : [2, 0];
}

export const byName = (a: string, b: string): number => a.localeCompare(b, 'es');

/** De menor a mayor: XS, S, M… y los números por su valor. */
export function bySize(a: string, b: string): number {
  const [kindA, placeA] = sizeRank(a);
  const [kindB, placeB] = sizeRank(b);
  return kindA - kindB || placeA - placeB || byName(a, b);
}

const distinct = (values: readonly (string | null)[]): readonly string[] => [...new Set(values.filter((value): value is string => !!value))];

/** Lo mismo que hace el servidor, sobre una lista que ya se tiene: del más nuevo al más viejo, filtrada y por páginas. */
export function searchProducts(products: readonly StoreProduct[], query: ProductQuery): ProductPage {
  const catalog = productsFor(products, 'all');
  const found = filterProducts(catalog, query);
  return {
    items: found.slice(query.page * query.pageSize, (query.page + 1) * query.pageSize),
    total: found.length,
    options: {
      category: distinct(catalog.map((product) => product.category)),
      type: distinct(catalog.map((product) => product.type)),
      brand: distinct(catalog.map((product) => product.brand)),
      size: distinct(catalog.flatMap((product) => product.sizes.filter((entry) => entry.stock > 0).map((entry) => entry.size))),
    },
  };
}

export const totalStock = (product: StoreProduct): number => product.sizes.reduce((total, entry) => total + entry.stock, 0);

/** Un producto de relleno: da la forma a una tarjeta o a una ficha mientras la de verdad llega, tapada por el skeleton. */
export const pendingProduct = (index: number): StoreProduct => ({
  id: `pending-${index}`,
  name: 'Nombre del producto',
  description: 'Una línea de lo que dice la descripción del producto.',
  price: 450,
  brand: 'Marca',
  category: 'Categoría',
  type: 'Tipo',
  images: [],
  featured: false,
  likes: 0,
  createdAt: '',
  sizes: [{ size: 'M', stock: 1 }],
});

/** Los que pide una sección: los destacados, los más nuevos o todos; siempre del más nuevo al más viejo. */
export function productsFor(products: readonly StoreProduct[], source: string): readonly StoreProduct[] {
  const newest = [...products].sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  return source === 'featured' ? newest.filter((product) => product.featured) : newest;
}

/** Cuántos productos se sugieren al pie de una ficha. */
const RELATED_PRODUCTS = 4;

/** Las que se sugieren junto a una: con existencias, sin repetir y sin ella, primero las de su tipo. */
export function relatedProducts(product: StoreProduct, candidates: readonly StoreProduct[]): { readonly items: readonly StoreProduct[]; readonly full: boolean } {
  const seen = new Set([product.id]);
  const items = [...candidates]
    .sort((a, b) => Number(b.type === product.type) - Number(a.type === product.type))
    .filter((item) => !seen.has(item.id) && !!seen.add(item.id) && item.sizes.some((entry) => entry.stock > 0))
    .slice(0, RELATED_PRODUCTS);
  return { items, full: items.length === RELATED_PRODUCTS };
}
