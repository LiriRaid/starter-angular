import { sampleImage, type SectionItem, type StoreSection } from '@core/store-design/store-design';

/** Un producto de muestra: mientras no hay catálogo, las secciones de productos dibujan tarjetas de ejemplo con la cantidad pedida. */
export interface SampleProduct {
  readonly name: string;
  readonly price: string;
  readonly image: string;
}

/** Una colección o categoría de muestra, con su foto. */
export interface SampleCollection {
  readonly name: string;
  readonly image: string;
}

const SAMPLE_COLLECTIONS = ['Bolsos', 'Accesorios', 'Papelería', 'Viaje', 'Regalos', 'Hogar'];
const SAMPLE_CATEGORIES = ['Mujer', 'Hombre', 'Niños', 'Ofertas', 'Nuevos', 'Básicos'];
const SAMPLE_NAMES = ['Bolso de cuero', 'Cinturón trenzado', 'Cartera mini', 'Libreta A5', 'Llavero', 'Mochila', 'Tarjetero', 'Agenda'];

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

export function sampleProducts(limit: number, overrides: readonly SectionItem[] = []): SampleProduct[] {
  return Array.from({ length: limit }, (_, index) => ({
    name: SAMPLE_NAMES[index % SAMPLE_NAMES.length] ?? 'Producto',
    price: `$${(19 + index * 7).toFixed(2)}`,
    image: sampleImage(30 + index * 40, ''),
  })).map((sample, index) => {
    const override = overrides[index];
    if (!override) return sample;
    const price = Number(override['price']);
    return {
      ...sample,
      image: override['imageUrl'] || sample.image,
      name: override['name']?.trim() || sample.name,
      price: override['price'] !== '' && Number.isFinite(price) && price >= 0 ? `$${price.toFixed(2)}` : sample.price,
    };
  });
}

/** Los productos de ejemplo con los nombres y precios que quedaron en el borrador del backoffice. */
export function sectionProducts(section: StoreSection, limit: number): SampleProduct[] {
  return sampleProducts(limit, settingItems(section, 'products'));
}

export function sampleCollections(source: string, limit: number): SampleCollection[] {
  const names = source === 'categories' ? SAMPLE_CATEGORIES : SAMPLE_COLLECTIONS;
  return Array.from({ length: limit }, (_, index) => ({ name: names[index % names.length] ?? '', image: sampleImage(60 + index * 50, '') }));
}
