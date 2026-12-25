import { CURRENCY_SYMBOL as STORE_CURRENCY_SYMBOL, formatPrice as formatStorePrice } from '@shared/utils/format-price';
import { sampleImage, type SectionItem, type StoreSection } from '@shared/store-design/store-design';
import { productsFor, type StoreProduct } from './store-products';

/** Un producto de muestra: mientras no hay catálogo, las secciones de productos dibujan tarjetas de ejemplo con la cantidad pedida. */
export interface SampleProduct {
  readonly name: string;
  /** El precio ya con su moneda, listo para mostrar. */
  readonly price: string;
  /** El precio como número, para volver a editarlo. */
  readonly amount: number;
  readonly image: string;
}

/** La moneda de la tienda es la del negocio (`shared/utils/format-price.ts`): el panel y la tienda escriben igual los precios. */
export { STORE_CURRENCY_SYMBOL, formatStorePrice };

/** Una colección o categoría de muestra, con su foto. */
export interface SampleCollection {
  readonly name: string;
  readonly image: string;
}

const SAMPLE_COLLECTIONS = ['Bolsos', 'Accesorios', 'Papelería', 'Viaje', 'Regalos', 'Hogar'];
const SAMPLE_TYPES = ['Taza', 'Mochila', 'Lámpara'];
const SAMPLE_CATEGORIES = ['Hogar', 'Tecnología', 'Accesorios', 'Ofertas', 'Nuevos', 'Básicos'];
const SAMPLE_NAMES = [
  'Bolso de cuero',
  'Cinturón trenzado',
  'Cartera mini',
  'Libreta A5',
  'Llavero',
  'Mochila',
  'Tarjetero',
  'Agenda',
];

/** Un ajuste de texto o número como texto; cualquier otro valor, vacío. */
export function settingText(section: StoreSection, key: string): string {
  const value = section.settings[key];
  return typeof value === 'string' || typeof value === 'number' ? String(value) : '';
}

/** Un texto largo partido en párrafos: uno por línea con algo escrito. */
export function settingParagraphs(section: StoreSection, key: string): string[] {
  return settingText(section, key)
    .split('\n')
    .filter((line) => line.trim());
}

/** Los elementos de una lista (diapositivas, imágenes, columnas, hitos), o ninguno. */
export function settingItems(section: StoreSection, key: string): readonly SectionItem[] {
  const value = section.settings[key];
  return Array.isArray(value) ? value : [];
}

/** Un ajuste de número, o `fallback` si no lo es. */
export function settingNumber(section: StoreSection, key: string, fallback: number): number {
  return Number(section.settings[key]) || fallback;
}

/** Los productos publicados que dibuja una sección de productos: las de su fuente, hasta su cantidad. */
export function shownProducts(catalog: readonly StoreProduct[], section: StoreSection): readonly StoreProduct[] {
  return productsFor(catalog, settingText(section, 'source')).slice(0, settingNumber(section, 'limit', 0));
}

export function sampleProducts(
  limit: number,
  overrides: readonly SectionItem[] = [],
): SampleProduct[] {
  return Array.from({ length: limit }, (_, index) => ({
    name: SAMPLE_NAMES[index % SAMPLE_NAMES.length] ?? 'Producto',
    price: formatStorePrice(19 + index * 7),
    amount: 19 + index * 7,
    image: sampleImage(30 + index * 40, ''),
  })).map((sample, index) => {
    const override = overrides[index];
    if (!override) return sample;
    const price = Number(override['price']);
    const valid = override['price'] !== '' && Number.isFinite(price) && price >= 0;
    return {
      ...sample,
      image: override['imageUrl'] || sample.image,
      name: override['name']?.trim() || sample.name,
      price: valid ? formatStorePrice(price) : sample.price,
      amount: valid ? price : sample.amount,
    };
  });
}

/** Productos de muestra completos, con marca, categoría y variantes: lo que la vista previa dibuja mientras no hay ninguno. */
export function sampleStoreProducts(limit: number): StoreProduct[] {
  return sampleProducts(limit).map((sample, index) => ({
    id: `muestra-${index}`,
    name: sample.name,
    description: '',
    price: sample.amount,
    brand: 'Muestra',
    category: index % 2 ? 'Hombre' : 'Mujer',
    type: SAMPLE_TYPES[index % SAMPLE_TYPES.length] ?? null,
    images: [sample.image],
    featured: index % 3 === 0,
    likes: 0,
    createdAt: new Date(Date.UTC(2026, 0, 28 - index)).toISOString(),
    sizes: [
      { size: 'S', stock: index % 4 === 1 ? 0 : 1 },
      { size: 'M', stock: index % 5 === 4 ? 0 : 2 },
    ],
  }));
}

/** Los productos de ejemplo con los nombres y precios que quedaron en el borrador del backoffice. */
export function sectionProducts(section: StoreSection, limit: number): SampleProduct[] {
  return sampleProducts(limit, settingItems(section, 'products'));
}

export function sampleCollections(source: string, limit: number): SampleCollection[] {
  const names = source === 'categories' ? SAMPLE_CATEGORIES : SAMPLE_COLLECTIONS;
  return Array.from({ length: limit }, (_, index) => ({
    name: names[index % names.length] ?? '',
    image: sampleImage(60 + index * 50, ''),
  }));
}
