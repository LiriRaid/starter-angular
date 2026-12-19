import { sanitizeSectionColors, sanitizeStoreTheme, type SectionColors, type StoreTheme } from './store-theme';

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

export type SectionTypeId =
  | 'header'
  | 'text'
  | 'multicolumn'
  | 'timeline'
  | 'carousel'
  | 'image-banner'
  | 'image-with-text'
  | 'split-banner'
  | 'two-images'
  | 'four-images'
  | 'gallery'
  | 'catalog'
  | 'product-carousel'
  | 'collection-list'
  | 'featured-product'
  | 'newsletter';

/** El grupo bajo el que se ofrece un tipo en el catálogo «Agregar sección». */
export type SectionGroupId = 'navigation' | 'text' | 'media' | 'products' | 'other';

export interface SectionGroup {
  readonly id: SectionGroupId;
  readonly label: string;
}

/** Un elemento de una lista (una diapositiva, una imagen de la galería): solo textos. */
export type SectionItem = Readonly<Record<string, string>>;
export type SettingValue = string | number | boolean | readonly SectionItem[];
export type SectionSettings = Readonly<Record<string, SettingValue>>;

/**
 * Lo que tiene tamaño en una sección: sus títulos (`heading`, los grandes; `title`, el de encima de una rejilla), su texto,
 * la marca y los enlaces del header, y sus botones.
 */
export type SizeRole = 'heading' | 'title' | 'text' | 'brand' | 'links' | 'buttons';
/** El tamaño de cada rol: un token de `typography-styles.css` (`subtitle-2`) o, en los botones, un tamaño de `sa-button`. */
export type SectionSizes = Readonly<Partial<Record<SizeRole, string>>>;

/** Punto focal en porcentaje, independiente para cada tamaño de pantalla. */
export interface ImageFocus { readonly x: number; readonly y: number }
export type ImageFraming = Readonly<Record<string, Readonly<Partial<Record<'desktop' | 'mobile', ImageFocus>>>>>;

/** La identidad pertenece al elemento, no a su URL ni a su posición en la lista. */
export function itemFramingKey(field: string, item: SectionItem, imageKey: string): string {
  return `item:${field}:${item['__frameId']}:${imageKey}`;
}

export interface StoreSection {
  readonly id: string;
  readonly type: SectionTypeId;
  readonly visible: boolean;
  readonly settings: SectionSettings;
  readonly framing?: ImageFraming;
  /** Sus colores, si no lleva los de la tienda. */
  readonly colors?: SectionColors;
  /** Los tamaños que se le eligieron; los demás roles de su tipo llevan el de fábrica. */
  readonly sizes?: SectionSizes;
}

export interface StoreDesign {
  readonly version: number;
  readonly theme: StoreTheme;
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
  | { readonly kind: 'text' | 'textarea' | 'link' | 'image' | 'id'; readonly key: string; readonly label: string; readonly hint?: string }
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
    }
  | { readonly kind: 'products'; readonly key: string; readonly label: string; readonly max: number };

/** Un campo de lista: diapositivas, imágenes, columnas, hitos. */
export type ItemsField = Extract<SectionField, { kind: 'items' }>;

export interface SectionType {
  readonly id: SectionTypeId;
  readonly group: SectionGroupId;
  /** Solo puede haber una de este tipo y siempre es la primera de la portada: no se arrastra ni se duplica. */
  readonly pinned?: boolean;
  readonly label: string;
  readonly description: string;
  /** Un icono de `sa-icon`. */
  readonly icon: string;
  readonly fields: readonly SectionField[];
  readonly defaults: () => SectionSettings;
  /** Los roles con tamaño de este tipo, en el orden en que se ofrecen, con el de fábrica de cada uno. */
  readonly sizes: SectionSizes;
}

/** Una imagen de muestra que no pide nada a la red: un degradado con su texto. */
export function sampleImage(hue: number, label: string): string {
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 600"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="hsl(${hue} 70% 62%)"/><stop offset="1" stop-color="hsl(${(hue + 40) % 360} 65% 38%)"/></linearGradient></defs><rect width="800" height="600" fill="url(#g)"/><text x="400" y="315" font-family="sans-serif" font-size="44" fill="#fff" text-anchor="middle">${label}</text></svg>`;
  return `data:image/svg+xml;utf8,${encodeURIComponent(svg)}`;
}

const ALIGNMENTS: SelectOption[] = [
  { label: 'Izquierda', value: 'left' },
  { label: 'Centro', value: 'center' },
  { label: 'Derecha', value: 'right' },
];

const HEIGHTS: SelectOption[] = [
  { label: 'Baja', value: 'small' },
  { label: 'Media', value: 'medium' },
  { label: 'Alta', value: 'large' },
];

const POSITIONS: SelectOption[] = [
  { label: 'Izquierda', value: 'left' },
  { label: 'Derecha', value: 'right' },
];

const CONTENT_POSITIONS: SelectOption[] = [
  { label: 'Arriba izquierda', value: 'top-left' },
  { label: 'Arriba centro', value: 'top-center' },
  { label: 'Arriba derecha', value: 'top-right' },
  { label: 'Centro izquierda', value: 'center-left' },
  { label: 'Centro', value: 'center' },
  { label: 'Centro derecha', value: 'center-right' },
  { label: 'Abajo izquierda', value: 'bottom-left' },
  { label: 'Abajo centro', value: 'bottom-center' },
  { label: 'Abajo derecha', value: 'bottom-right' },
];

const PRODUCT_SOURCES: SelectOption[] = [
  { label: 'Destacados', value: 'featured' },
  { label: 'Novedades', value: 'new' },
  { label: 'Todos', value: 'all' },
];

const COLUMNS = (values: string[]): SelectOption[] => values.map((value) => ({ label: value, value }));

/** Un token de tipografía de `typography-styles.css` con su tamaño en píxeles. */
const TYPE_SIZE = (label: string, value: string, px: number): SelectOption => ({ label: `${label} · ${px} px`, value });
const HEADING_SIZES: SelectOption[] = [
  TYPE_SIZE('Título 1', 'tittle-1', 48),
  TYPE_SIZE('Título 2', 'tittle-2', 40),
  TYPE_SIZE('Título 4', 'tittle-4', 32),
  TYPE_SIZE('Subtítulo 1', 'subtitle-1', 30),
  TYPE_SIZE('Subtítulo 2', 'subtitle-2', 26),
  TYPE_SIZE('Subtítulo 3', 'subtitle-3', 20),
  TYPE_SIZE('Cuerpo 1', 'body-1', 18),
];
const BRAND_SIZES: SelectOption[] = [TYPE_SIZE('Subtítulo 1', 'subtitle-1', 30), TYPE_SIZE('Subtítulo 2', 'subtitle-2', 26), TYPE_SIZE('Subtítulo 3', 'subtitle-3', 20), TYPE_SIZE('Cuerpo 1', 'body-1', 18), TYPE_SIZE('Cuerpo 2', 'body-2', 16)];
const TEXT_SIZES: SelectOption[] = [TYPE_SIZE('Cuerpo 1', 'body-1', 18), TYPE_SIZE('Cuerpo 2', 'body-2', 16), TYPE_SIZE('Pie 1', 'caption-1', 14), TYPE_SIZE('Pie 2', 'caption-2', 12)];

/** El alto de cada tamaño de `sa-button` (`sa-button.css`), en rem, antes de la escala de botones de las preferencias. */
const BUTTON_HEIGHTS: Readonly<Record<string, number>> = { xsmall: 1.75, small: 2.375, medium: 2.5, high: 2.625, large: 2.75 };
const BUTTON_NAMES: Readonly<Record<string, string>> = { xsmall: 'Extrapequeño', small: 'Pequeño', medium: 'Mediano', high: 'Grande', large: 'Extra grande' };
const BUTTON_SIZES: SelectOption[] = Object.entries(BUTTON_HEIGHTS).map(([value, height]) => ({
  label: `${BUTTON_NAMES[value]} · ${Math.round(height * 16)} px de alto`,
  value,
}));

/** Cada rol con su nombre en el panel, las opciones que ofrece y la variable CSS con que lo leen las secciones. */
export const SIZE_ROLES: Readonly<Record<SizeRole, { readonly label: string; readonly options: SelectOption[]; readonly variable: string }>> = {
  heading: { label: 'Título', options: HEADING_SIZES, variable: '--store-heading-size' },
  title: { label: 'Título', options: HEADING_SIZES, variable: '--store-title-size' },
  text: { label: 'Texto', options: TEXT_SIZES, variable: '--store-text-size' },
  brand: { label: 'Marca', options: BRAND_SIZES, variable: '--store-brand-size' },
  links: { label: 'Enlaces', options: TEXT_SIZES, variable: '--store-links-size' },
  buttons: { label: 'Botones', options: BUTTON_SIZES, variable: '--store-button-height' },
};

const HEADING_TEXT: SectionSizes = { heading: 'subtitle-2', text: 'caption-1' };
const HEADING_TEXT_BUTTONS: SectionSizes = { ...HEADING_TEXT, buttons: 'medium' };
const TITLE_TEXT: SectionSizes = { title: 'body-1', text: 'caption-1' };

/** Los grupos del catálogo «Agregar sección», en su orden. */
export const SECTION_GROUPS: readonly SectionGroup[] = [
  { id: 'navigation', label: 'Navegación' },
  { id: 'text', label: 'Texto' },
  { id: 'media', label: 'Medios' },
  { id: 'products', label: 'Productos' },
  { id: 'other', label: 'Otros' },
];

export const SECTION_TYPES: readonly SectionType[] = [
  {
    id: 'header',
    group: 'navigation',
    pinned: true,
    label: 'Header',
    description: 'La marca, los enlaces y los botones de la tienda, siempre arriba: en pastilla al bajar o fijo.',
    icon: 'LayoutPanelTop',
    fields: [
      {
        kind: 'select',
        key: 'mode',
        label: 'Al bajar',
        options: [
          { label: 'Se vuelve una pastilla', value: 'pill' },
          { label: 'Se queda fijo arriba', value: 'fixed' },
        ],
      },
      { kind: 'text', key: 'brand', label: 'Nombre de la tienda' },
      { kind: 'image', key: 'logoUrl', label: 'Logo', hint: 'El nombre sale al lado del logo. Déjalo vacío para mostrar solo el logo.' },
      { kind: 'items', key: 'links', label: 'Enlaces', itemLabel: 'Enlace', min: 0, max: 8, fields: [{ kind: 'text', key: 'label', label: 'Texto' }, { kind: 'link', key: 'href', label: 'Enlace' }] },
      { kind: 'toggle', key: 'showSearch', label: 'Mostrar el buscador' },
      { kind: 'number', key: 'searchWidth', label: 'Ancho del buscador (rem)', min: 1, max: 40 },
      { kind: 'toggle', key: 'showAccount', label: 'Mostrar la cuenta' },
      { kind: 'toggle', key: 'showCart', label: 'Mostrar el carrito' },
    ],
    defaults: () => ({
      mode: 'pill',
      brand: 'Tu tienda',
      logoUrl: '',
      links: [
        { label: 'Inicio', href: '/' },
        { label: 'Novedades', href: '/novedades' },
        { label: 'Tienda', href: '/tienda' },
        { label: 'Nosotros', href: '/nosotros' },
      ],
      showSearch: true,
      searchWidth: 16,
      showAccount: true,
      showCart: true,
    }),
    sizes: { brand: 'body-1', links: 'caption-1', buttons: 'medium' },
  },
  {
    id: 'text',
    group: 'text',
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
    sizes: HEADING_TEXT_BUTTONS,
  },
  {
    id: 'multicolumn',
    group: 'text',
    label: 'Columnas',
    description: 'De dos a cuatro columnas, cada una con su imagen, su título, su texto y su enlace.',
    icon: 'Columns3',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'textarea', key: 'body', label: 'Texto', hint: 'Cada línea es un párrafo.' },
      { kind: 'select', key: 'columns', label: 'Columnas', options: COLUMNS(['2', '3', '4']) },
      {
        kind: 'select',
        key: 'style',
        label: 'Estilo',
        options: [
          { label: 'Simple', value: 'plain' },
          { label: 'Tarjeta', value: 'card' },
        ],
      },
      { kind: 'items', key: 'blocks', label: 'Columnas', itemLabel: 'Columna', min: 1, max: 12, fields: [{ kind: 'image', key: 'imageUrl', label: 'Imagen' }, { kind: 'text', key: 'title', label: 'Título' }, { kind: 'text', key: 'body', label: 'Texto' }, { kind: 'link', key: 'href', label: 'Enlace' }] },
    ],
    defaults: () => ({
      heading: 'Por qué comprar aquí',
      body: '',
      columns: '3',
      style: 'card',
      blocks: [
        { imageUrl: sampleImage(180, 'Envío'), title: 'Envío en 48 h', body: 'A todo el país, con seguimiento.', href: '' },
        { imageUrl: sampleImage(40, 'Cambios'), title: 'Cambios fáciles', body: 'Tienes 30 días para cambiarlo.', href: '' },
        { imageUrl: sampleImage(280, 'Pago'), title: 'Pago seguro', body: 'Tarjeta, transferencia o contra entrega.', href: '' },
      ],
    }),
    sizes: TITLE_TEXT,
  },
  {
    id: 'timeline',
    group: 'text',
    label: 'Línea de tiempo',
    description: 'Hitos en orden, con su etiqueta, su título, su texto y una imagen, alternados o en columna.',
    icon: 'Milestone',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      {
        kind: 'select',
        key: 'layout',
        label: 'Disposición',
        options: [
          { label: 'Alternada', value: 'alternating' },
          { label: 'En columna', value: 'stacked' },
        ],
      },
      { kind: 'items', key: 'items', label: 'Hitos', itemLabel: 'Hito', min: 1, max: 12, fields: [{ kind: 'text', key: 'label', label: 'Etiqueta' }, { kind: 'text', key: 'title', label: 'Título' }, { kind: 'text', key: 'body', label: 'Texto' }, { kind: 'image', key: 'imageUrl', label: 'Imagen' }] },
    ],
    defaults: () => ({
      heading: 'Nuestra historia',
      layout: 'alternating',
      items: [
        { label: '2018', title: 'El primer taller', body: 'Empezamos con una mesa y dos herramientas.', imageUrl: sampleImage(25, '') },
        { label: '2021', title: 'La primera tienda', body: 'Abrimos las puertas en el centro.', imageUrl: sampleImage(200, '') },
        { label: '2024', title: 'En línea', body: 'Ahora llegamos a todo el país.', imageUrl: sampleImage(300, '') },
      ],
    }),
    sizes: TITLE_TEXT,
  },
  {
    id: 'carousel',
    group: 'media',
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
    sizes: HEADING_TEXT,
  },
  {
    id: 'image-banner',
    group: 'media',
    label: 'Banner con imagen',
    description: 'Una imagen a lo ancho con un velo, un título, un texto y un botón encima.',
    icon: 'GalleryHorizontal',
    fields: [
      { kind: 'image', key: 'imageUrl', label: 'Imagen' },
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'textarea', key: 'body', label: 'Texto', hint: 'Cada línea es un párrafo.' },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
      { kind: 'link', key: 'buttonHref', label: 'Enlace del botón', hint: '/ruta, #ancla, https://… o mailto:…' },
      { kind: 'select', key: 'height', label: 'Altura', options: HEIGHTS },
      { kind: 'number', key: 'overlay', label: 'Oscurecer la imagen (%)', min: 0, max: 80 },
      {
        kind: 'select',
        key: 'contentPosition',
        label: 'Posición del texto',
        options: CONTENT_POSITIONS,
      },
    ],
    defaults: () => ({ imageUrl: sampleImage(250, ''), heading: 'La colección de invierno', body: 'Abrigo, textura y color para los días fríos.', buttonLabel: 'Comprar ahora', buttonHref: '/tienda', height: 'medium', overlay: 30, contentPosition: 'center' }),
    sizes: HEADING_TEXT_BUTTONS,
  },
  {
    id: 'image-with-text',
    group: 'media',
    label: 'Imagen con texto',
    description: 'Una imagen a un lado y, al otro, un antetítulo, un título, un texto y un botón.',
    icon: 'PanelLeft',
    fields: [
      { kind: 'image', key: 'imageUrl', label: 'Imagen' },
      { kind: 'text', key: 'imageAlt', label: 'Descripción de la imagen' },
      { kind: 'select', key: 'imagePosition', label: 'Imagen a la', options: POSITIONS },
      { kind: 'text', key: 'eyebrow', label: 'Antetítulo' },
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'textarea', key: 'body', label: 'Texto', hint: 'Cada línea es un párrafo.' },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
      { kind: 'link', key: 'buttonHref', label: 'Enlace del botón', hint: '/ruta, #ancla, https://… o mailto:…' },
    ],
    defaults: () => ({ imageUrl: sampleImage(30, 'Taller'), imageAlt: 'El taller', imagePosition: 'left', eyebrow: 'Hecho a mano', heading: 'Del taller a tu casa', body: 'Cada pieza pasa por las mismas manos de principio a fin.', buttonLabel: 'Conócenos', buttonHref: '/nosotros' }),
    sizes: HEADING_TEXT_BUTTONS,
  },
  {
    id: 'split-banner',
    group: 'media',
    label: 'Banner dividido',
    description: 'Una imagen y una frase grande, mitad y mitad.',
    icon: 'Columns2',
    fields: [
      { kind: 'image', key: 'imageUrl', label: 'Imagen' },
      { kind: 'text', key: 'text', label: 'Frase' },
    ],
    defaults: () => ({ imageUrl: sampleImage(150, ''), text: 'Menos cosas, mejor hechas.' }),
    sizes: { heading: 'subtitle-2' },
  },
  {
    id: 'two-images',
    group: 'media',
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
    sizes: { heading: 'subtitle-3' },
  },
  {
    id: 'four-images',
    group: 'media',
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
    sizes: TITLE_TEXT,
  },
  {
    id: 'gallery',
    group: 'media',
    label: 'Galería',
    description: 'Una rejilla de imágenes de dos a doce, en dos, tres o cuatro columnas.',
    icon: 'Images',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'select', key: 'columns', label: 'Columnas', options: COLUMNS(['2', '3', '4']) },
      { kind: 'items', key: 'images', label: 'Imágenes', itemLabel: 'Imagen', min: 2, max: 12, fields: [{ kind: 'image', key: 'imageUrl', label: 'Imagen' }, { kind: 'text', key: 'alt', label: 'Descripción' }] },
    ],
    defaults: () => ({
      heading: 'Galería',
      columns: '3',
      images: [0, 1, 2, 3, 4, 5].map((index) => ({ imageUrl: sampleImage(index * 55, `Foto ${index + 1}`), alt: `Foto ${index + 1}` })),
    }),
    sizes: { title: 'body-1' },
  },
  {
    id: 'catalog',
    group: 'products',
    label: 'Catálogo de productos',
    description: 'Una rejilla de productos del catálogo, con un botón para ver todos.',
    icon: 'Tag',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'select', key: 'source', label: 'Productos', options: PRODUCT_SOURCES },
      { kind: 'number', key: 'limit', label: 'Cantidad', min: 1, max: 24 },
      { kind: 'products', key: 'products', label: 'Productos', max: 24 },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
      { kind: 'link', key: 'buttonHref', label: 'Enlace del botón' },
    ],
    defaults: () => ({ heading: 'Más vendidos', source: 'featured', limit: 8, products: [], buttonLabel: 'Ver todo', buttonHref: '/tienda' }),
    sizes: TITLE_TEXT,
  },
  {
    id: 'product-carousel',
    group: 'products',
    label: 'Carrusel de productos',
    description: 'Una fila de productos que se recorre de lado, con un botón para ver todos.',
    icon: 'GalleryHorizontalEnd',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'select', key: 'source', label: 'Productos', options: PRODUCT_SOURCES },
      { kind: 'number', key: 'limit', label: 'Cantidad', min: 2, max: 24 },
      { kind: 'products', key: 'products', label: 'Productos', max: 24 },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
      { kind: 'link', key: 'buttonHref', label: 'Enlace del botón' },
    ],
    defaults: () => ({ heading: 'Novedades', source: 'new', limit: 8, products: [], buttonLabel: 'Ver todo', buttonHref: '/tienda' }),
    sizes: TITLE_TEXT,
  },
  {
    id: 'collection-list',
    group: 'products',
    label: 'Lista de colecciones',
    description: 'Las colecciones o las categorías de la tienda, cada una con su imagen.',
    icon: 'Shapes',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      {
        kind: 'select',
        key: 'source',
        label: 'Mostrar',
        options: [
          { label: 'Colecciones', value: 'collections' },
          { label: 'Categorías', value: 'categories' },
        ],
      },
      { kind: 'number', key: 'limit', label: 'Cantidad', min: 1, max: 12 },
    ],
    defaults: () => ({ heading: 'Colecciones', source: 'collections', limit: 3 }),
    sizes: TITLE_TEXT,
  },
  {
    id: 'featured-product',
    group: 'products',
    label: 'Producto destacado',
    description: 'Un producto con su foto grande, su precio y el botón para agregarlo al carrito.',
    icon: 'Star',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'id', key: 'productId', label: 'Producto', hint: 'El id del producto en el catálogo; la vista previa muestra uno de muestra.' },
      { kind: 'image', key: 'imageUrl', label: 'Imagen del producto' },
    ],
    defaults: () => ({ heading: 'El favorito de la temporada', productId: '', imageUrl: '' }),
    sizes: { ...TITLE_TEXT, buttons: 'medium' },
  },
  {
    id: 'newsletter',
    group: 'other',
    label: 'Boletín',
    description: 'Un título, un texto y el campo para suscribirse al correo de la tienda.',
    icon: 'Mail',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'textarea', key: 'body', label: 'Texto', hint: 'Cada línea es un párrafo.' },
      { kind: 'text', key: 'placeholder', label: 'Texto del campo' },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
    ],
    defaults: () => ({ heading: 'Únete a la lista', body: 'Novedades y descuentos, una vez al mes.', placeholder: 'Tu correo', buttonLabel: 'Suscribirme' }),
    sizes: HEADING_TEXT_BUTTONS,
  },
];

const TYPES = new Map(SECTION_TYPES.map((type) => [type.id, type]));

export const sectionType = (id: string): SectionType | undefined => TYPES.get(id as SectionTypeId);

export function createSection(type: SectionTypeId, id: string): StoreSection {
  const definition = TYPES.get(type);
  if (!definition) throw new Error(`Unknown section type "${type}".`);
  return sanitizeSection({ id, type, visible: true, settings: definition.defaults() })!;
}

/** Lo que se lee de una sección en su tarjeta: su título, o el nombre de su tipo. */
export function sectionSummary(section: StoreSection): string {
  const heading = section.settings['heading'];
  return typeof heading === 'string' && heading.trim() ? heading.trim() : (sectionType(section.type)?.label ?? section.type);
}

const SECTION_ID = /^[A-Za-z0-9_-]{1,64}$/;

const text = (value: unknown, max: number): string | undefined => (typeof value === 'string' ? value.slice(0, max) : undefined);

/** Una foto que aún no está en un almacenamiento: su dirección solo sirve en la página que la creó. */
export const isTemporaryImage = (value: unknown): boolean => typeof value === 'string' && /^blob:https?:\/\/[^\s]+$/i.test(value);

/** `https://…` o una ruta propia (`/x`, no `//x`); las imágenes de muestra son SVG en línea y las temporales, `blob:`. */
export function safeImage(value: unknown): string | undefined {
  if (typeof value !== 'string') return undefined;
  if (value === '' || isTemporaryImage(value)) return value;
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
    case 'id':
      return typeof value === 'string' ? (value === '' || SECTION_ID.test(value) ? value : '') : fallback;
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
      const withImages = field.key !== 'slides' && field.fields.some((itemField) => itemField.kind === 'image');
      const claimed = new Set<string>();
      const items = source.slice(0, field.max).map((item: unknown) => {
        const stored = (typeof item === 'object' && item !== null ? item : {}) as Record<string, unknown>;
        const clean = Object.fromEntries(field.fields.map((itemField) => [itemField.key, itemValue(itemField, stored[itemField.key])]));
        const id = stored['__frameId'];
        if (withImages && typeof id === 'string' && /^[A-Za-z0-9_-]{1,40}$/.test(id) && !claimed.has(id)) {
          clean['__frameId'] = id;
          claimed.add(id);
        }
        return clean;
      });
      const blank = Object.fromEntries(field.fields.map((itemField) => [itemField.key, '']));
      while (items.length < field.min) items.push({ ...blank });
      if (withImages) for (const item of items) {
        if (item['__frameId']) continue;
        let index = 0;
        while (claimed.has(`f${index}`)) index++;
        item['__frameId'] = `f${index}`;
        claimed.add(item['__frameId']);
      }
      return items;
    }
    case 'products': {
      const source = Array.isArray(value) ? value : Array.isArray(fallback) ? fallback : [];
      return source.slice(0, field.max).map((product: unknown) => {
        const stored = (typeof product === 'object' && product !== null ? product : {}) as Record<string, unknown>;
        const price = stored['price'] === '' ? '' : typeof stored['price'] === 'string' && /^\d{1,8}(?:\.\d{1,2})?$/.test(stored['price']) ? stored['price'] : '0.00';
        const imageUrl = safeImage(stored['imageUrl']);
        return { name: text(stored['name'], MAX_TEXT) ?? '', price, ...(imageUrl ? { imageUrl } : {}) };
      });
    }
  }
}

function sanitizeFraming(stored: unknown, settings: SectionSettings, definition: SectionType): ImageFraming | undefined {
  if (typeof stored !== 'object' || stored === null || Array.isArray(stored)) return undefined;
  const imageValues = new Set<string>();
  const itemKeys = new Set<string>();
  for (const field of definition.fields) {
    const value = settings[field.key];
    if (field.kind === 'image' && typeof value === 'string') imageValues.add(value);
    else if (field.kind === 'items' && Array.isArray(value)) {
      const imageKeys = field.fields.filter((itemField) => itemField.kind === 'image').map((itemField) => itemField.key);
      for (const item of value) for (const key of imageKeys) if (typeof item[key] === 'string' && safeImage(item[key])) {
        imageValues.add(item[key]);
        if (item['__frameId']) itemKeys.add(itemFramingKey(field.key, item, key));
      }
    } else if (field.kind === 'products' && Array.isArray(value)) {
      value.forEach((item, index) => {
        if (typeof item['imageUrl'] === 'string' && safeImage(item['imageUrl'])) {
          imageValues.add(item['imageUrl']);
          itemKeys.add(`product:${index}`);
        }
      });
    }
  }
  const result: Record<string, Partial<Record<'desktop' | 'mobile', ImageFocus>>> = {};
  for (const [url, value] of Object.entries(stored).slice(0, 24)) {
    if ((!itemKeys.has(url) && (!imageValues.has(url) || !safeImage(url))) || typeof value !== 'object' || value === null || Array.isArray(value)) continue;
    const entry = value as Record<string, unknown>;
    const modes: Partial<Record<'desktop' | 'mobile', ImageFocus>> = {};
    for (const mode of ['desktop', 'mobile'] as const) {
      const point = entry[mode];
      if (typeof point !== 'object' || point === null || Array.isArray(point)) continue;
      const { x, y } = point as Record<string, unknown>;
      if (typeof x !== 'number' || !Number.isFinite(x) || typeof y !== 'number' || !Number.isFinite(y)) continue;
      modes[mode] = { x: Math.max(0, Math.min(100, Math.round(x))), y: Math.max(0, Math.min(100, Math.round(y))) };
    }
    if (Object.keys(modes).length) result[url] = modes;
  }
  return Object.keys(result).length ? result : undefined;
}

function sanitizeSection(stored: unknown): StoreSection | undefined {
  if (typeof stored !== 'object' || stored === null) return undefined;
  const { id, type, visible, settings, colors, sizes, framing } = stored as Record<string, unknown>;
  const definition = typeof type === 'string' ? sectionType(type) : undefined;
  if (!definition || typeof id !== 'string' || !SECTION_ID.test(id)) return undefined;
  const given = (typeof settings === 'object' && settings !== null ? settings : {}) as Record<string, unknown>;
  const defaults = definition.defaults();
  const clean: Record<string, SettingValue> = {};
  for (const field of definition.fields) {
    const value = fieldValue(field, given[field.key], defaults[field.key]);
    if (value !== undefined) clean[field.key] = value;
  }
  const own = sanitizeSectionColors(colors);
  const chosenSizes = sanitizeSectionSizes(definition, sizes);
  const chosenFraming = sanitizeFraming(framing, clean, definition);
  return { id, type: definition.id, visible: typeof visible === 'boolean' ? visible : true, settings: clean, ...(own ? { colors: own } : {}), ...(chosenSizes ? { sizes: chosenSizes } : {}), ...(chosenFraming ? { framing: chosenFraming } : {}) };
}

/** Los tamaños guardados que su tipo tiene y que están entre las opciones del rol, o ninguno. */
function sanitizeSectionSizes(definition: SectionType, stored: unknown): SectionSizes | undefined {
  const given = (typeof stored === 'object' && stored !== null ? stored : {}) as Record<string, unknown>;
  const roles = (Object.keys(definition.sizes) as SizeRole[]).filter((role) => SIZE_ROLES[role].options.some((option) => option.value === given[role]));
  return roles.length > 0 ? (Object.fromEntries(roles.map((role) => [role, given[role]])) as SectionSizes) : undefined;
}

/** El tamaño de un rol en una sección: el elegido o el de fábrica de su tipo. */
export function sectionSize(section: Pick<StoreSection, 'type' | 'sizes'>, role: SizeRole): string | undefined {
  return section.sizes?.[role] ?? sectionType(section.type)?.sizes[role];
}

/** Las variables CSS con los tamaños de cada rol de la sección: un token de tipografía o el alto de un botón de `sa-button`. */
export function sectionSizeVariables(section: Pick<StoreSection, 'type' | 'sizes'>): Record<string, string> {
  const roles = Object.keys(sectionType(section.type)?.sizes ?? {}) as SizeRole[];
  return Object.fromEntries(
    roles.map((role) => {
      const size = sectionSize(section, role) ?? '';
      const value = role === 'buttons' ? `calc(${BUTTON_HEIGHTS[size] ?? BUTTON_HEIGHTS['medium']}rem * var(--sa-ui-button-scale, 1))` : `var(--font-size-${size})`;
      return [SIZE_ROLES[role].variable, value];
    }),
  );
}

/**
 * El documento como se guarda: en lugar de cada foto temporal, que nadie más podría ver, la imagen que reemplazó
 * (`replaced`, por la dirección de la foto), o ninguna.
 */
export function withoutTemporaryImages(design: StoreDesign, replaced: ReadonlyMap<string, string>): StoreDesign {
  const clean = <T>(value: T): T | string => (isTemporaryImage(value) ? (replaced.get(String(value)) ?? '') : value);
  const sections = design.sections.map((section) => {
    const temporaryKeys = new Set<string>();
    for (const field of sectionType(section.type)?.fields ?? []) {
      const value = section.settings[field.key];
      if (!Array.isArray(value)) continue;
      if (field.kind === 'items') {
        const images = field.fields.filter((item) => item.kind === 'image');
        for (const item of value) for (const image of images) {
          if (item['__frameId'] && isTemporaryImage(item[image.key])) temporaryKeys.add(itemFramingKey(field.key, item, image.key));
        }
      } else if (field.kind === 'products') {
        value.forEach((item, index) => { if (isTemporaryImage(item['imageUrl'])) temporaryKeys.add(`product:${index}`); });
      }
    }
    return {
    ...section,
    ...(section.framing ? { framing: Object.fromEntries(Object.entries(section.framing).filter(([url]) => !isTemporaryImage(url) && !temporaryKeys.has(url))) } : {}),
    settings: Object.fromEntries(
      Object.entries(section.settings).map(([key, value]) => [
        key,
        Array.isArray(value) ? (value as readonly SectionItem[]).map((item) => Object.fromEntries(Object.entries(item).map(([itemKey, text]) => [itemKey, clean(text)]))) : clean(value),
      ]),
    ),
    };
  });
  return { ...design, sections };
}

/** Deja solo lo válido: tipos conocidos, ids únicos, campos de su tipo con valores en sus límites, colores de la paleta, y los tipos `pinned` una sola vez y primero. */
export function sanitizeStoreDesign(stored: unknown): StoreDesign {
  const { sections, theme } = (typeof stored === 'object' && stored !== null ? stored : {}) as Record<string, unknown>;
  const seen = new Set<string>();
  const pinned: StoreSection[] = [];
  const clean: StoreSection[] = [];
  for (const entry of Array.isArray(sections) ? sections : []) {
    const section = sanitizeSection(entry);
    if (!section || seen.has(section.id)) continue;
    const target = sectionType(section.type)?.pinned ? pinned : clean;
    if (target === pinned && pinned.some((other) => other.type === section.type)) continue;
    seen.add(section.id);
    target.push(section);
  }
  return { version: STORE_DESIGN_VERSION, theme: sanitizeStoreTheme(theme), sections: [...pinned, ...clean].slice(0, MAX_SECTIONS) };
}
