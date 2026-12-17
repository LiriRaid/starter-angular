/**
 * El contrato del diseño de la tienda (ADR-0030): la portada es una lista ordenada de secciones de un registro cerrado de
 * tipos, cada una con sus ajustes. Lo usan el backoffice, que lo edita, y la tienda, que lo dibuja: los dos limpian el
 * documento con `sanitizeStoreDesign` y nunca confían en lo guardado. Un tipo nuevo se agrega aquí con sus campos y sus
 * valores de fábrica; un tipo desconocido se salta, así el backoffice y la tienda pueden actualizarse por separado.
 */

/** Sube cuando cambia el significado de un campo; agregar un tipo no la cambia. */
export const STORE_DESIGN_VERSION = 1;

export const MAX_SECTIONS = 30;
const MAX_TEXT = 200;
const MAX_BODY = 2000;
const MAX_URL = 2048;
const MAX_INLINE_IMAGE = 4000;

export type SectionTypeId = 'text' | 'carousel' | 'four-images' | 'two-images' | 'gallery' | 'catalog';

/** Un elemento de una lista (una diapositiva, una imagen de la galería): solo textos. */
export type SectionItem = Readonly<Record<string, string>>;
export type SettingValue = string | number | boolean | readonly SectionItem[];
export type SectionSettings = Readonly<Record<string, SettingValue>>;

export interface StoreSection {
  readonly id: string;
  readonly type: SectionTypeId;
  readonly visible: boolean;
  readonly settings: SectionSettings;
}

export interface StoreDesign {
  readonly version: number;
  readonly sections: readonly StoreSection[];
}

export interface SelectOption {
  readonly label: string;
  readonly value: string;
}

/** Un campo de un elemento de una lista. */
export type ItemField = { readonly kind: 'text' | 'image' | 'link'; readonly key: string; readonly label: string };

/** Un campo del formulario de una sección: cómo se edita y cómo se valida. */
export type SectionField =
  | { readonly kind: 'text' | 'textarea' | 'link' | 'image'; readonly key: string; readonly label: string; readonly hint?: string }
  | { readonly kind: 'select'; readonly key: string; readonly label: string; readonly options: SelectOption[] }
  | { readonly kind: 'toggle'; readonly key: string; readonly label: string }
  | { readonly kind: 'number'; readonly key: string; readonly label: string; readonly min: number; readonly max: number }
  | {
      readonly kind: 'items';
      readonly key: string;
      readonly label: string;
      readonly itemLabel: string;
      readonly min: number;
      readonly max: number;
      readonly fields: readonly ItemField[];
    };

export interface SectionType {
  readonly id: SectionTypeId;
  readonly label: string;
  readonly description: string;
  /** Un icono de `sa-icon`. */
  readonly icon: string;
  readonly fields: readonly SectionField[];
  readonly defaults: () => SectionSettings;
}

/** Una imagen de muestra que no pide nada a la red: un degradado con su texto. */
export function sampleImage(hue: number, label: string): string {
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 600"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="hsl(${hue} 70% 62%)"/><stop offset="1" stop-color="hsl(${(hue + 40) % 360} 65% 38%)"/></linearGradient></defs><rect width="800" height="600" fill="url(#g)"/><text x="400" y="315" font-family="sans-serif" font-size="44" fill="#fff" text-anchor="middle">${label}</text></svg>`;
  return `data:image/svg+xml;utf8,${encodeURIComponent(svg)}`;
}

const ALIGNMENTS: SelectOption[] = [
  { label: 'Izquierda', value: 'left' },
  { label: 'Centro', value: 'center' },
];

const HEIGHTS: SelectOption[] = [
  { label: 'Baja', value: 'small' },
  { label: 'Media', value: 'medium' },
  { label: 'Alta', value: 'large' },
];

export const SECTION_TYPES: readonly SectionType[] = [
  {
    id: 'text',
    label: 'Texto',
    description: 'Un antetítulo, un título, un párrafo y un botón.',
    icon: 'Type',
    fields: [
      { kind: 'text', key: 'eyebrow', label: 'Antetítulo' },
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'textarea', key: 'body', label: 'Texto', hint: 'Cada línea es un párrafo.' },
      { kind: 'select', key: 'alignment', label: 'Alineación', options: ALIGNMENTS },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
      { kind: 'link', key: 'buttonHref', label: 'Enlace del botón', hint: '/ruta, #ancla, https://… o mailto:…' },
    ],
    defaults: () => ({ eyebrow: 'Nueva colección', heading: 'Hecho para durar', body: 'Piezas pensadas para el día a día, con materiales que mejoran con el uso.', alignment: 'center', buttonLabel: 'Ver colección', buttonHref: '/tienda' }),
  },
  {
    id: 'carousel',
    label: 'Carrusel',
    description: 'Diapositivas con imagen, título y texto, que pasan solas o con las flechas.',
    icon: 'SquarePlay',
    fields: [
      { kind: 'items', key: 'slides', label: 'Diapositivas', itemLabel: 'Diapositiva', min: 1, max: 6, fields: [{ kind: 'image', key: 'imageUrl', label: 'Imagen' }, { kind: 'text', key: 'heading', label: 'Título' }, { kind: 'text', key: 'body', label: 'Texto' }] },
      { kind: 'select', key: 'height', label: 'Altura', options: HEIGHTS },
      { kind: 'toggle', key: 'autoplay', label: 'Pasar solas' },
      { kind: 'number', key: 'interval', label: 'Segundos por diapositiva', min: 3, max: 10 },
    ],
    defaults: () => ({
      slides: [
        { imageUrl: sampleImage(210, 'Diapositiva 1'), heading: 'Temporada nueva', body: 'Lo último ya está en la tienda.' },
        { imageUrl: sampleImage(330, 'Diapositiva 2'), heading: 'Envío gratis', body: 'En compras desde $50.' },
      ],
      height: 'medium',
      autoplay: true,
      interval: 5,
    }),
  },
  {
    id: 'four-images',
    label: 'Cuatro imágenes',
    description: 'Cuatro imágenes en fila, cada una con su texto y su enlace.',
    icon: 'LayoutGrid',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'items', key: 'items', label: 'Imágenes', itemLabel: 'Imagen', min: 4, max: 4, fields: [{ kind: 'image', key: 'imageUrl', label: 'Imagen' }, { kind: 'text', key: 'caption', label: 'Texto' }, { kind: 'link', key: 'href', label: 'Enlace' }] },
    ],
    defaults: () => ({
      heading: 'Compra por categoría',
      items: [0, 1, 2, 3].map((index) => ({ imageUrl: sampleImage(20 + index * 70, `Categoría ${index + 1}`), caption: `Categoría ${index + 1}`, href: '/tienda' })),
    }),
  },
  {
    id: 'two-images',
    label: 'Dos imágenes grandes',
    description: 'Dos imágenes a lo ancho, con un título y un enlace sobre cada una.',
    icon: 'Image',
    fields: [{ kind: 'items', key: 'items', label: 'Imágenes', itemLabel: 'Imagen', min: 2, max: 2, fields: [{ kind: 'image', key: 'imageUrl', label: 'Imagen' }, { kind: 'text', key: 'heading', label: 'Título' }, { kind: 'link', key: 'href', label: 'Enlace' }] }],
    defaults: () => ({
      items: [
        { imageUrl: sampleImage(160, 'Mujer'), heading: 'Mujer', href: '/mujer' },
        { imageUrl: sampleImage(260, 'Hombre'), heading: 'Hombre', href: '/hombre' },
      ],
    }),
  },
  {
    id: 'gallery',
    label: 'Galería',
    description: 'Una rejilla de imágenes de dos a doce, en dos, tres o cuatro columnas.',
    icon: 'LayoutGrid',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'select', key: 'columns', label: 'Columnas', options: ['2', '3', '4'].map((value) => ({ label: value, value })) },
      { kind: 'items', key: 'images', label: 'Imágenes', itemLabel: 'Imagen', min: 2, max: 12, fields: [{ kind: 'image', key: 'imageUrl', label: 'Imagen' }, { kind: 'text', key: 'alt', label: 'Descripción' }] },
    ],
    defaults: () => ({
      heading: 'Galería',
      columns: '3',
      images: [0, 1, 2, 3, 4, 5].map((index) => ({ imageUrl: sampleImage(index * 55, `Foto ${index + 1}`), alt: `Foto ${index + 1}` })),
    }),
  },
  {
    id: 'catalog',
    label: 'Catálogo de productos',
    description: 'Una rejilla de productos del catálogo, con un botón para ver todos.',
    icon: 'Tag',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      {
        kind: 'select',
        key: 'source',
        label: 'Productos',
        options: [
          { label: 'Destacados', value: 'featured' },
          { label: 'Novedades', value: 'new' },
          { label: 'Todos', value: 'all' },
        ],
      },
      { kind: 'number', key: 'limit', label: 'Cantidad', min: 1, max: 24 },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
      { kind: 'link', key: 'buttonHref', label: 'Enlace del botón' },
    ],
    defaults: () => ({ heading: 'Más vendidos', source: 'featured', limit: 8, buttonLabel: 'Ver todo', buttonHref: '/tienda' }),
  },
];

const TYPES = new Map(SECTION_TYPES.map((type) => [type.id, type]));

export const sectionType = (id: string): SectionType | undefined => TYPES.get(id as SectionTypeId);

export function createSection(type: SectionTypeId, id: string): StoreSection {
  const definition = TYPES.get(type);
  if (!definition) throw new Error(`Unknown section type "${type}".`);
  return { id, type, visible: true, settings: definition.defaults() };
}

/** Lo que se lee de una sección en su tarjeta: su título, o el nombre de su tipo. */
export function sectionSummary(section: StoreSection): string {
  const heading = section.settings['heading'];
  return typeof heading === 'string' && heading.trim() ? heading.trim() : (sectionType(section.type)?.label ?? section.type);
}

const SECTION_ID = /^[A-Za-z0-9_-]{1,64}$/;

const text = (value: unknown, max: number): string | undefined => (typeof value === 'string' ? value.slice(0, max) : undefined);

/** `https://…` o una ruta propia (`/x`, no `//x`); las imágenes de muestra son SVG en línea. */
function safeImage(value: unknown): string | undefined {
  if (typeof value !== 'string') return undefined;
  if (value === '') return '';
  if (value.startsWith('data:image/svg+xml') && value.length <= MAX_INLINE_IMAGE) return value;
  return isSafePath(value) ? value : '';
}

function isSafePath(value: string): boolean {
  if (value.length > MAX_URL || value.includes('\\')) return false;
  return /^https?:\/\/[^\s]+$/i.test(value) || /^\/(?!\/)[^\s]*$/.test(value);
}

/** Lo de una imagen, más `#ancla` y `mailto:`. */
function safeLink(value: unknown): string | undefined {
  if (typeof value !== 'string') return undefined;
  if (value === '') return '';
  return isSafePath(value) || /^#[a-z][a-z0-9-]{0,40}$/.test(value) || /^mailto:[^\s]+$/i.test(value) ? value : '';
}

function itemValue(field: ItemField, value: unknown): string {
  if (field.kind === 'image') return safeImage(value) ?? '';
  if (field.kind === 'link') return safeLink(value) ?? '';
  return text(value, MAX_TEXT) ?? '';
}

function fieldValue(field: SectionField, value: unknown, fallback: SettingValue | undefined): SettingValue | undefined {
  switch (field.kind) {
    case 'text':
      return text(value, MAX_TEXT) ?? fallback;
    case 'textarea':
      return text(value, MAX_BODY) ?? fallback;
    case 'image':
      return safeImage(value) ?? fallback;
    case 'link':
      return safeLink(value) ?? fallback;
    case 'toggle':
      return typeof value === 'boolean' ? value : fallback;
    case 'select':
      return typeof value === 'string' && field.options.some((option) => option.value === value) ? value : fallback;
    case 'number':
      return typeof value === 'number' && Number.isFinite(value) ? Math.min(field.max, Math.max(field.min, Math.round(value))) : fallback;
    case 'items': {
      const source = Array.isArray(value) ? value : Array.isArray(fallback) ? fallback : [];
      const items = source.slice(0, field.max).map((item: unknown) => {
        const stored = (typeof item === 'object' && item !== null ? item : {}) as Record<string, unknown>;
        return Object.fromEntries(field.fields.map((itemField) => [itemField.key, itemValue(itemField, stored[itemField.key])]));
      });
      const blank = Object.fromEntries(field.fields.map((itemField) => [itemField.key, '']));
      while (items.length < field.min) items.push(blank);
      return items;
    }
  }
}

function sanitizeSection(stored: unknown): StoreSection | undefined {
  if (typeof stored !== 'object' || stored === null) return undefined;
  const { id, type, visible, settings } = stored as Record<string, unknown>;
  const definition = typeof type === 'string' ? sectionType(type) : undefined;
  if (!definition || typeof id !== 'string' || !SECTION_ID.test(id)) return undefined;
  const given = (typeof settings === 'object' && settings !== null ? settings : {}) as Record<string, unknown>;
  const defaults = definition.defaults();
  const clean: Record<string, SettingValue> = {};
  for (const field of definition.fields) {
    const value = fieldValue(field, given[field.key], defaults[field.key]);
    if (value !== undefined) clean[field.key] = value;
  }
  return { id, type: definition.id, visible: typeof visible === 'boolean' ? visible : true, settings: clean };
}

/** Deja solo lo válido: tipos conocidos, ids únicos, campos de su tipo con valores en sus límites. */
export function sanitizeStoreDesign(stored: unknown): StoreDesign {
  const sections = typeof stored === 'object' && stored !== null ? (stored as Record<string, unknown>)['sections'] : undefined;
  const seen = new Set<string>();
  const clean: StoreSection[] = [];
  for (const entry of Array.isArray(sections) ? sections : []) {
    const section = sanitizeSection(entry);
    if (!section || seen.has(section.id)) continue;
    seen.add(section.id);
    clean.push(section);
    if (clean.length === MAX_SECTIONS) break;
  }
  return { version: STORE_DESIGN_VERSION, sections: clean };
}
