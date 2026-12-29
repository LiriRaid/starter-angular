import { sampleImage } from '@shared/data/sample-image';
import { DEFAULT_PAGES, sanitizePages, type StorePage } from './store-pages';
import {
  sanitizeSectionColors,
  sanitizeStoreTheme,
  type SectionColors,
  type StoreTheme,
} from './store-theme';

/**
 * El contrato del diseño de la tienda: la portada es una lista ordenada de secciones de un registro cerrado de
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
  | 'shop'
  | 'product-carousel'
  | 'collection-list'
  | 'featured-product'
  | 'announcement'
  | 'footer'
  | 'benefits'
  | 'faq'
  | 'contact'
  | 'chat';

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
export type SizeRole = 'heading' | 'title' | 'text' | 'brand' | 'logo' | 'links' | 'buttons';
/** El tamaño de cada rol: un token de `typography-styles.css` (`subtitle-2`) o, en los botones, un tamaño de `sa-button`. */
export type SectionSizes = Readonly<Partial<Record<SizeRole, string>>>;

/** Punto focal en porcentaje, independiente para cada tamaño de pantalla. */
export interface ImageFocus {
  readonly x: number;
  readonly y: number;
}
export type ImageFraming = Readonly<
  Record<string, Readonly<Partial<Record<'desktop' | 'mobile', ImageFocus>>>>
>;

/** La identidad pertenece al elemento, no a su URL ni a su posición en la lista. */
export function itemFramingKey(field: string, item: SectionItem, imageKey: string): string {
  return `item:${field}:${item['__frameId']}:${imageKey}`;
}

export interface StoreSection {
  /** Sin asignación explícita, el bloque pertenece a Inicio; el header es compartido. */
  readonly pageId?: string;
  readonly id: string;
  readonly type: SectionTypeId;
  readonly visible: boolean;
  readonly settings: SectionSettings;
  readonly framing?: ImageFraming;
  /** Sus colores, si no lleva los de la tienda. */
  readonly colors?: SectionColors;
  /** Los tamaños que se le eligieron; los demás roles de su tipo llevan el de fábrica. */
  readonly sizes?: SectionSizes;
  /** Los que se eligieron aparte para un ancho de móvil; un rol sin elegir es automático: sale del de escritorio. */
  readonly mobileSizes?: SectionSizes;
}

export interface StoreDesign {
  readonly pages: readonly StorePage[];
  readonly version: number;
  readonly theme: StoreTheme;
  readonly sections: readonly StoreSection[];
}

export interface SelectOption {
  readonly label: string;
  readonly value: string;
}

/** Un campo de un elemento de una lista. */
export type ItemField = {
  readonly key: string;
  readonly label: string;
  readonly hint?: string;
} & (
  | { readonly kind: 'text' | 'textarea' | 'image' | 'link' }
  | { readonly kind: 'select'; readonly options: SelectOption[] }
);

/** Un campo del formulario de una sección: cómo se edita y cómo se valida. */
export type SectionField =
  | {
      readonly kind: 'text' | 'textarea' | 'link' | 'image' | 'id';
      readonly key: string;
      readonly label: string;
      readonly hint?: string;
    }
  | {
      readonly kind: 'select';
      readonly key: string;
      readonly label: string;
      readonly options: SelectOption[];
    }
  | {
      readonly kind: 'toggle';
      readonly key: string;
      readonly label: string;
      /** Solo se ofrece mientras otro ajuste de la sección tiene este valor. */
      readonly showWhen?: { readonly key: string; readonly equals: string };
    }
  | {
      readonly kind: 'number';
      readonly key: string;
      readonly label: string;
      readonly min: number;
      readonly max: number;
    }
  | {
      readonly kind: 'items';
      readonly key: string;
      readonly label: string;
      /** Lo que dice el botón que abre la lista, cuando el título completo no cabe en él. */
      readonly shortLabel?: string;
      readonly itemLabel: string;
      readonly min: number;
      readonly max: number;
      readonly fields: readonly ItemField[];
    }
  | {
      readonly kind: 'products';
      readonly key: string;
      readonly label: string;
      readonly max: number;
    };

/** Un campo de lista: diapositivas, imágenes, columnas, hitos. */
export type ItemsField = Extract<SectionField, { kind: 'items' }>;

export interface SectionType {
  readonly id: SectionTypeId;
  readonly group: SectionGroupId;
  /** Solo puede haber una de este tipo, sale en todas las páginas y siempre va arriba o abajo del todo: no se arrastra ni se duplica. */
  readonly pinned?: 'top' | 'bottom';
  readonly label: string;
  readonly description: string;
  /** Un icono de `sa-icon`. */
  readonly icon: string;
  readonly fields: readonly SectionField[];
  readonly defaults: () => SectionSettings;
  /** Los roles con tamaño de este tipo, en el orden en que se ofrecen, con el de fábrica de cada uno. */
  readonly sizes: SectionSizes;
}

/** Las fotos de muestra se dibujan igual en el panel y en la tienda (`shared/data/sample-image.ts`). */
export { sampleImage };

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

/** Por dónde puede arrastrar el visitante una foto en el teléfono. */
const PANS: SelectOption[] = [
  { label: 'No', value: 'none' },
  { label: 'De lado', value: 'x' },
  { label: 'Arriba y abajo', value: 'y' },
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

/** Los iconos de una columna, por su nombre en `sa-icon`; sin icono, la columna lleva su imagen. */
const COLUMN_ICONS: SelectOption[] = [
  { label: 'Sin icono (usa la imagen)', value: '' },
  ...(
    [
      ['Envío', 'Truck'],
      ['Garantía', 'ShieldCheck'],
      ['Atención', 'Headset'],
      ['Mensaje', 'MessageCircle'],
      ['Pago', 'CreditCard'],
      ['Regalo', 'Gift'],
      ['Favorito', 'Heart'],
      ['Estrella', 'Star'],
      ['Novedad', 'Sparkles'],
      ['Producto', 'Shirt'],
      ['Variante', 'Ruler'],
      ['Bolsa', 'ShoppingBag'],
      ['Precio', 'Tag'],
      ['Cambios', 'Refresh'],
      ['Horario', 'Clock'],
      ['Ubicación', 'Location'],
      ['Teléfono', 'Phone'],
      ['Listo', 'CheckCircle'],
    ] as const
  ).map(([label, value]) => ({ label, value })),
];

const PRODUCT_SOURCES: SelectOption[] = [
  { label: 'Destacados', value: 'featured' },
  { label: 'Novedades', value: 'new' },
  { label: 'Todos', value: 'all' },
];

const COLUMNS = (values: string[]): SelectOption[] =>
  values.map((value) => ({ label: value, value }));

/** Un token de tipografía de `typography-styles.css` con su tamaño en píxeles. */
const TYPE_SIZE = (label: string, value: string, px: number): SelectOption => ({
  label: `${label} · ${px} px`,
  value,
});
const HEADING_SIZES: SelectOption[] = [
  TYPE_SIZE('Título 1', 'tittle-1', 48),
  TYPE_SIZE('Título 2', 'tittle-2', 40),
  TYPE_SIZE('Título 4', 'tittle-4', 32),
  TYPE_SIZE('Subtítulo 1', 'subtitle-1', 30),
  TYPE_SIZE('Subtítulo 2', 'subtitle-2', 26),
  TYPE_SIZE('Subtítulo 3', 'subtitle-3', 20),
  TYPE_SIZE('Cuerpo 1', 'body-1', 18),
];
const BRAND_SIZES: SelectOption[] = [
  TYPE_SIZE('Subtítulo 1', 'subtitle-1', 30),
  TYPE_SIZE('Subtítulo 2', 'subtitle-2', 26),
  TYPE_SIZE('Subtítulo 3', 'subtitle-3', 20),
  TYPE_SIZE('Cuerpo 1', 'body-1', 18),
  TYPE_SIZE('Cuerpo 2', 'body-2', 16),
];
const TEXT_SIZES: SelectOption[] = [
  TYPE_SIZE('Cuerpo 1', 'body-1', 18),
  TYPE_SIZE('Cuerpo 2', 'body-2', 16),
  TYPE_SIZE('Pie 1', 'caption-1', 14),
  TYPE_SIZE('Pie 2', 'caption-2', 12),
];

/** El alto de cada tamaño de `sa-button` (`sa-button.css`), en rem, antes de la escala de botones de las preferencias. */
const BUTTON_HEIGHTS: Readonly<Record<string, number>> = {
  xsmall: 1.75,
  small: 2.375,
  medium: 2.5,
  high: 2.625,
  large: 2.75,
};
const BUTTON_NAMES: Readonly<Record<string, string>> = {
  xsmall: 'Extrapequeño',
  small: 'Pequeño',
  medium: 'Mediano',
  high: 'Grande',
  large: 'Extra grande',
};
const BUTTON_SIZES: SelectOption[] = Object.entries(BUTTON_HEIGHTS).map(([value, height]) => ({
  label: `${BUTTON_NAMES[value]} · ${Math.round(height * 16)} px de alto`,
  value,
}));

/** El alto del logo del header en cada tamaño, en rem: la escala de los iconos del sistema (24 · 32 · 44 · 56 · 80 px). */
const LOGO_HEIGHTS: Readonly<Record<string, number>> = {
  sm: 1.5,
  md: 2,
  lg: 2.75,
  xl: 3.5,
  '2xl': 5,
};
const LOGO_NAMES: Readonly<Record<string, string>> = {
  sm: 'Pequeño',
  md: 'Mediano',
  lg: 'Grande',
  xl: 'Extra grande',
  '2xl': 'Enorme',
};
const LOGO_SIZES: SelectOption[] = Object.entries(LOGO_HEIGHTS).map(([value, height]) => ({
  label: `${LOGO_NAMES[value]} · ${Math.round(height * 16)} px de alto`,
  value,
}));

/** Cada rol con su nombre en el panel, las opciones que ofrece y la variable CSS con que lo leen las secciones. */
export const SIZE_ROLES: Readonly<
  Record<
    SizeRole,
    { readonly label: string; readonly options: SelectOption[]; readonly variable: string }
  >
> = {
  heading: { label: 'Título', options: HEADING_SIZES, variable: '--store-heading-size' },
  title: { label: 'Título', options: HEADING_SIZES, variable: '--store-title-size' },
  text: { label: 'Texto', options: TEXT_SIZES, variable: '--store-text-size' },
  brand: { label: 'Marca', options: BRAND_SIZES, variable: '--store-brand-size' },
  logo: { label: 'Logo', options: LOGO_SIZES, variable: '--store-logo-height' },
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

/** Las redes que se pueden seguir desde el footer. */
export const SOCIAL_NETWORKS = [
  { value: 'instagram', label: 'Instagram' },
  { value: 'facebook', label: 'Facebook' },
  { value: 'tiktok', label: 'TikTok' },
  { value: 'whatsapp', label: 'WhatsApp' },
  { value: 'youtube', label: 'YouTube' },
  { value: 'x', label: 'X' },
  { value: 'telegram', label: 'Telegram' },
] as const;

const footerLinks = (key: string, label: string): SectionField => ({
  kind: 'items',
  key,
  label,
  shortLabel: 'Enlaces',
  itemLabel: 'Enlace',
  min: 0,
  max: 8,
  fields: [
    { kind: 'text', key: 'label', label: 'Texto' },
    { kind: 'link', key: 'href', label: 'Enlace' },
  ],
});

/** Cómo pasa una tarjeta a la foto de otra variante. */
const PHOTO_CHANGE_FIELD: SectionField = {
  kind: 'select',
  key: 'photoChange',
  label: 'Al cambiar de variante',
  options: [
    { label: 'Fundido', value: 'fade' },
    { label: 'Deslizar', value: 'slide' },
    { label: 'Zoom suave', value: 'zoom' },
    { label: 'Sin animación', value: 'none' },
  ],
};

const BASE_SECTION_TYPES: readonly SectionType[] = [
  {
    id: 'header',
    group: 'navigation',
    pinned: 'top',
    label: 'Header',
    description:
      'La marca, los enlaces y los botones de la tienda, siempre arriba: en pastilla al bajar o fijo.',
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
      {
        kind: 'select',
        key: 'brandFont',
        label: 'Tipo de letra del nombre',
        options: [
          { label: 'Cinzel', value: 'cinzel' },
          { label: 'Playfair Display', value: 'playfair' },
          { label: 'Cormorant Garamond', value: 'cormorant' },
          { label: 'Great Vibes (manuscrita)', value: 'great-vibes' },
          { label: 'La de la tienda', value: 'inter' },
        ],
      },
      {
        kind: 'image',
        key: 'logoUrl',
        label: 'Logo',
        hint: 'El nombre sale al lado del logo. Déjalo vacío para mostrar solo el logo.',
      },
      {
        kind: 'items',
        key: 'links',
        label: 'Enlaces',
        itemLabel: 'Enlace',
        min: 0,
        max: 20,
        fields: [
          { kind: 'text', key: 'label', label: 'Texto' },
          {
            kind: 'link',
            key: 'href',
            label: 'Página de destino',
            hint: 'El enlace abre la página elegida. Sus bloques se administran por separado.',
          },
        ],
      },
      { kind: 'toggle', key: 'showSearch', label: 'Mostrar el buscador' },
      { kind: 'number', key: 'searchWidth', label: 'Ancho del buscador (rem)', min: 1, max: 40 },
      { kind: 'toggle', key: 'showAccount', label: 'Mostrar la cuenta' },
      { kind: 'toggle', key: 'showCart', label: 'Mostrar el carrito' },
    ],
    defaults: () => ({
      mode: 'pill',
      brand: 'Tu tienda',
      brandFont: 'cinzel',
      logoUrl: '',
      links: [
        { label: 'Inicio', href: '/home' },
        { label: 'Novedades', href: '/new-arrivals' },
        { label: 'Tienda', href: '/store' },
        { label: 'Nosotros', href: '/about' },
      ],
      showSearch: true,
      searchWidth: 16,
      showAccount: true,
      showCart: true,
    }),
    sizes: { brand: 'body-1', logo: 'lg', links: 'caption-1', buttons: 'medium' },
  },
  {
    id: 'announcement',
    group: 'navigation',
    label: 'Barra de anuncio',
    description: 'Una franja delgada con uno o varios avisos, cada uno con su enlace: ofertas, envíos o temporada.',
    icon: 'Sparkles',
    fields: [
      {
        kind: 'items',
        key: 'messages',
        label: 'Avisos',
        itemLabel: 'Aviso',
        min: 1,
        max: 8,
        fields: [
          { kind: 'text', key: 'message', label: 'Aviso' },
          { kind: 'text', key: 'linkLabel', label: 'Texto del enlace' },
          { kind: 'link', key: 'linkHref', label: 'Enlace' },
        ],
      },
    ],
    defaults: () => ({ messages: [{ message: 'Nueva colección disponible', linkLabel: 'Ver novedades', linkHref: '/new-arrivals' }] }),
    sizes: { text: 'caption-1' },
  },
  {
    id: 'footer',
    group: 'navigation',
    pinned: 'bottom',
    label: 'Footer',
    description: 'El pie de la tienda, en todas las páginas: boletín, marca, redes, columnas de enlaces y derechos reservados.',
    icon: 'LayoutGrid',
    fields: [
      { kind: 'toggle', key: 'showNewsletter', label: 'Mostrar el boletín' },
      { kind: 'text', key: 'heading', label: 'Título del boletín' },
      { kind: 'textarea', key: 'body', label: 'Texto del boletín', hint: 'Cada línea es un párrafo.' },
      { kind: 'text', key: 'placeholder', label: 'Texto del campo' },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
      { kind: 'text', key: 'brand', label: 'Nombre de la tienda' },
      { kind: 'image', key: 'logoUrl', label: 'Logo' },
      { kind: 'textarea', key: 'tagline', label: 'Descripción de la tienda' },
      { kind: 'toggle', key: 'showSocial', label: 'Mostrar «Síguenos»' },
      {
        kind: 'items',
        key: 'socialLinks',
        label: 'Redes sociales',
        shortLabel: 'Redes',
        itemLabel: 'Red',
        min: 0,
        max: SOCIAL_NETWORKS.length,
        fields: [
          { kind: 'select', key: 'network', label: 'Red', options: [...SOCIAL_NETWORKS] },
          { kind: 'link', key: 'href', label: 'Dirección', hint: 'La de tu perfil. Para WhatsApp, https://wa.me/ con tu código de país y tu número.' },
        ],
      },
      { kind: 'text', key: 'infoTitle', label: 'Título de la 1.ª columna' },
      footerLinks('infoLinks', 'Enlaces de la 1.ª columna'),
      { kind: 'text', key: 'aboutTitle', label: 'Título de la 2.ª columna' },
      footerLinks('aboutLinks', 'Enlaces de la 2.ª columna'),
      { kind: 'text', key: 'policyTitle', label: 'Título de la 3.ª columna' },
      footerLinks('policyLinks', 'Enlaces de la 3.ª columna'),
      { kind: 'text', key: 'legal', label: 'Derechos reservados', hint: 'Sale después del año y el nombre de la tienda.' },
    ],
    defaults: () => ({
      showNewsletter: true,
      heading: 'Boletín',
      body: 'Suscríbete a nuestro boletín',
      placeholder: 'Tu correo',
      buttonLabel: 'Suscribirme',
      brand: 'Tu tienda',
      logoUrl: '',
      tagline: '',
      showSocial: false,
      socialLinks: [],
      infoTitle: 'Información',
      infoLinks: [
        { label: 'Tienda', href: '/store' },
        { label: 'Novedades', href: '/new-arrivals' },
      ],
      aboutTitle: 'Nosotros',
      aboutLinks: [{ label: 'Quiénes somos', href: '/about' }],
      policyTitle: 'Políticas',
      policyLinks: [
        { label: 'Privacidad', href: '' },
        { label: 'Términos y condiciones', href: '' },
      ],
      legal: 'Todos los derechos reservados.',
    }),
    sizes: { brand: 'subtitle-3', logo: 'xl', text: 'caption-1', buttons: 'medium' },
  },
  {
    id: 'chat',
    group: 'navigation',
    pinned: 'bottom',
    label: 'Chat',
    description: 'El botón flotante para escribirle a la tienda, en todas las páginas, abajo a la derecha.',
    icon: 'MessageCircle',
    fields: [
      { kind: 'text', key: 'title', label: 'Título' },
      { kind: 'text', key: 'subtitle', label: 'Texto bajo el título' },
      { kind: 'image', key: 'logoUrl', label: 'Logo', hint: 'Sin logo propio, el del header.' },
    ],
    defaults: () => ({ title: '', subtitle: 'Te respondemos por aquí', logoUrl: '' }),
    sizes: {},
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
      { kind: 'textarea', key: 'body', label: 'Texto', hint: 'Cada línea es un párrafo; una línea en MAYÚSCULAS es un subtítulo.' },
      { kind: 'select', key: 'alignment', label: 'Alineación', options: [...ALIGNMENTS, { label: 'Columna centrada', value: 'column' }] },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
      {
        kind: 'link',
        key: 'buttonHref',
        label: 'Enlace del botón',
        hint: '/ruta, #ancla, https://… o mailto:…',
      },
    ],
    defaults: () => ({
      eyebrow: 'Nueva colección',
      heading: 'Hecho para durar',
      body: 'Piezas pensadas para el día a día, con materiales que mejoran con el uso.',
      alignment: 'center',
      buttonLabel: 'Ver colección',
      buttonHref: '/store',
    }),
    sizes: HEADING_TEXT_BUTTONS,
  },
  {
    id: 'multicolumn',
    group: 'text',
    label: 'Columnas',
    description:
      'De dos a cuatro columnas, cada una con su imagen, su título, su texto y su enlace.',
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
      {
        kind: 'items',
        key: 'blocks',
        label: 'Columnas',
        itemLabel: 'Columna',
        min: 1,
        max: 12,
        fields: [
          { kind: 'select', key: 'icon', label: 'Icono', options: COLUMN_ICONS },
          { kind: 'image', key: 'imageUrl', label: 'Imagen' },
          { kind: 'text', key: 'title', label: 'Título' },
          { kind: 'text', key: 'body', label: 'Texto' },
          { kind: 'link', key: 'href', label: 'Enlace' },
        ],
      },
    ],
    defaults: () => ({
      heading: 'Por qué comprar aquí',
      body: '',
      columns: '3',
      style: 'card',
      blocks: [
        {
          imageUrl: sampleImage(180, 'Calidad'),
          title: 'Productos escogidos',
          body: 'Revisamos cada producto antes de ofrecerlo.',
          href: '',
        },
        {
          imageUrl: sampleImage(40, 'Variante'),
          title: 'Tu variante',
          body: 'Cada producto indica su variante; si dudas, escríbenos.',
          href: '',
        },
        {
          imageUrl: sampleImage(280, 'Atención'),
          title: 'Atención personal',
          body: 'Te acompañamos desde que pides hasta que recibes.',
          href: '',
        },
      ],
    }),
    sizes: TITLE_TEXT,
  },
  {
    id: 'timeline',
    group: 'text',
    label: 'Línea de tiempo',
    description:
      'Hitos en orden, con su etiqueta, su título, su texto y una imagen, alternados o en columna.',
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
      {
        kind: 'items',
        key: 'items',
        label: 'Hitos',
        itemLabel: 'Hito',
        min: 1,
        max: 12,
        fields: [
          { kind: 'text', key: 'label', label: 'Etiqueta' },
          { kind: 'text', key: 'title', label: 'Título' },
          { kind: 'text', key: 'body', label: 'Texto' },
          { kind: 'image', key: 'imageUrl', label: 'Imagen' },
        ],
      },
    ],
    defaults: () => ({
      heading: 'Nuestra historia',
      layout: 'alternating',
      items: [
        {
          label: '2018',
          title: 'El primer taller',
          body: 'Empezamos con una mesa y dos herramientas.',
          imageUrl: sampleImage(25, ''),
        },
        {
          label: '2021',
          title: 'La primera tienda',
          body: 'Abrimos las puertas en el centro.',
          imageUrl: sampleImage(200, ''),
        },
        {
          label: '2024',
          title: 'En línea',
          body: 'Ahora llegamos a todo el país.',
          imageUrl: sampleImage(300, ''),
        },
      ],
    }),
    sizes: TITLE_TEXT,
  },
  {
    id: 'benefits',
    group: 'text',
    label: 'Beneficios',
    description: 'Las razones para comprarte, cada una en su tarjeta con un título y un texto.',
    icon: 'CheckCircle',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      {
        kind: 'items',
        key: 'benefits',
        label: 'Beneficios',
        itemLabel: 'Beneficio',
        min: 1,
        max: 6,
        fields: [
          { kind: 'text', key: 'title', label: 'Título' },
          { kind: 'textarea', key: 'body', label: 'Texto' },
        ],
      },
    ],
    defaults: () => ({
      heading: 'Por qué elegirnos',
      benefits: [
        { title: 'Productos escogidos', body: 'Revisamos cada pedido antes de enviarlo.' },
        { title: 'Atención personal', body: 'Te ayudamos a encontrar tu variante.' },
        { title: 'Pedidos sin vueltas', body: 'Eliges, confirmas y te avisamos cada paso.' },
      ],
    }),
    sizes: TITLE_TEXT,
  },
  {
    id: 'faq',
    group: 'text',
    label: 'Preguntas frecuentes',
    description: 'Preguntas que se abren para leer su respuesta.',
    icon: 'CircleHelp',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      {
        kind: 'items',
        key: 'questions',
        label: 'Preguntas',
        itemLabel: 'Pregunta',
        min: 1,
        max: 12,
        fields: [
          { kind: 'text', key: 'question', label: 'Pregunta' },
          { kind: 'textarea', key: 'answer', label: 'Respuesta' },
        ],
      },
    ],
    defaults: () => ({
      heading: 'Preguntas frecuentes',
      questions: [
        { question: '¿Cómo sé cuál es mi variante?', answer: 'Cada producto indica su variante. Si tienes dudas, escríbenos antes de pedir.' },
        { question: '¿Cómo hago un pedido?', answer: 'Agrega los productos al carrito, confirma tus datos y sube el comprobante de tu transferencia.' },
        { question: '¿Cómo recibo mi pedido?', answer: 'Lo entregamos nosotros o un repartidor. El envío se cobra según tu zona.' },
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
      { kind: 'number', key: 'zoom', label: 'Acercar las fotos (%)', min: 100, max: 150 },
      {
        kind: 'items',
        key: 'slides',
        label: 'Diapositivas',
        itemLabel: 'Diapositiva',
        min: 1,
        max: 6,
        fields: [
          { kind: 'image', key: 'imageUrl', label: 'Imagen' },
          { kind: 'image', key: 'mobileImageUrl', label: 'Imagen para móvil (opcional)' },
          { kind: 'text', key: 'heading', label: 'Título' },
          { kind: 'text', key: 'body', label: 'Texto' },
        ],
      },
      { kind: 'select', key: 'height', label: 'Altura', options: HEIGHTS },
      { kind: 'toggle', key: 'autoplay', label: 'Pasar solas' },
      { kind: 'number', key: 'interval', label: 'Segundos por diapositiva', min: 3, max: 10 },
    ],
    defaults: () => ({
      zoom: 100,
      slides: [
        {
          imageUrl: sampleImage(210, 'Diapositiva 1', 1600, 900),
          mobileImageUrl: '',
          heading: 'Temporada nueva',
          body: 'Lo último ya está en la tienda.',
        },
        {
          imageUrl: sampleImage(330, 'Diapositiva 2', 900, 1200),
          mobileImageUrl: '',
          heading: 'Elige tu estilo',
          body: 'Productos escogidos una por una.',
        },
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
      { kind: 'select', key: 'pan', label: 'Arrastre del cliente en móvil', options: PANS },
      { kind: 'number', key: 'zoom', label: 'Acercar las fotos (%)', min: 100, max: 150 },
      { kind: 'image', key: 'imageUrl', label: 'Imagen' },
      { kind: 'image', key: 'mobileImageUrl', label: 'Imagen para móvil (opcional)' },
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'textarea', key: 'body', label: 'Texto', hint: 'Cada línea es un párrafo.' },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
      {
        kind: 'link',
        key: 'buttonHref',
        label: 'Enlace del botón',
        hint: '/ruta, #ancla, https://… o mailto:…',
      },
      { kind: 'select', key: 'height', label: 'Altura', options: HEIGHTS },
      { kind: 'number', key: 'overlay', label: 'Oscurecer la imagen (%)', min: 0, max: 80 },
      {
        kind: 'select',
        key: 'contentPosition',
        label: 'Posición del texto',
        options: CONTENT_POSITIONS,
      },
    ],
    defaults: () => ({
      pan: 'none',
      zoom: 100,
      imageUrl: sampleImage(250, ''),
      mobileImageUrl: '',
      heading: 'La colección de invierno',
      body: 'Abrigo, textura y color para los días fríos.',
      buttonLabel: 'Comprar ahora',
      buttonHref: '/store',
      height: 'medium',
      overlay: 30,
      contentPosition: 'center',
    }),
    sizes: HEADING_TEXT_BUTTONS,
  },
  {
    id: 'image-with-text',
    group: 'media',
    label: 'Imagen con texto',
    description: 'Una imagen a un lado y, al otro, un antetítulo, un título, un texto y un botón.',
    icon: 'PanelLeft',
    fields: [
      { kind: 'select', key: 'pan', label: 'Arrastre del cliente en móvil', options: PANS },
      { kind: 'number', key: 'zoom', label: 'Acercar las fotos (%)', min: 100, max: 150 },
      { kind: 'image', key: 'imageUrl', label: 'Imagen' },
      { kind: 'image', key: 'mobileImageUrl', label: 'Imagen para móvil (opcional)' },
      { kind: 'text', key: 'imageAlt', label: 'Descripción de la imagen' },
      { kind: 'select', key: 'imagePosition', label: 'Imagen a la', options: POSITIONS },
      { kind: 'text', key: 'eyebrow', label: 'Antetítulo' },
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'textarea', key: 'body', label: 'Texto', hint: 'Cada línea es un párrafo.' },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
      {
        kind: 'link',
        key: 'buttonHref',
        label: 'Enlace del botón',
        hint: '/ruta, #ancla, https://… o mailto:…',
      },
    ],
    defaults: () => ({
      pan: 'none',
      zoom: 100,
      imageUrl: sampleImage(30, 'Taller'),
          mobileImageUrl: '',
      imageAlt: 'El taller',
      imagePosition: 'left',
      eyebrow: 'Hecho a mano',
      heading: 'Del taller a tu casa',
      body: 'Cada pieza pasa por las mismas manos de principio a fin.',
      buttonLabel: 'Conócenos',
      buttonHref: '/about',
    }),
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
    fields: [
      { kind: 'select', key: 'pan', label: 'Arrastre del cliente en móvil', options: PANS },
      { kind: 'number', key: 'zoom', label: 'Acercar las fotos (%)', min: 100, max: 150 },
      {
        kind: 'items',
        key: 'items',
        label: 'Imágenes',
        itemLabel: 'Imagen',
        min: 2,
        max: 2,
        fields: [
          { kind: 'image', key: 'imageUrl', label: 'Imagen' },
          { kind: 'image', key: 'mobileImageUrl', label: 'Imagen para móvil (opcional)' },
          { kind: 'text', key: 'heading', label: 'Título' },
          { kind: 'link', key: 'href', label: 'Enlace' },
        ],
      },
    ],
    defaults: () => ({
      pan: 'none',
      zoom: 100,
      items: [
        { imageUrl: sampleImage(160, 'Mujer'), mobileImageUrl: '', heading: 'Mujer', href: '/store' },
        { imageUrl: sampleImage(260, 'Hombre'), mobileImageUrl: '', heading: 'Hombre', href: '/store' },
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
      {
        kind: 'items',
        key: 'items',
        label: 'Imágenes',
        itemLabel: 'Imagen',
        min: 4,
        max: 4,
        fields: [
          { kind: 'image', key: 'imageUrl', label: 'Imagen' },
          { kind: 'text', key: 'caption', label: 'Texto' },
          { kind: 'link', key: 'href', label: 'Enlace' },
        ],
      },
    ],
    defaults: () => ({
      heading: 'Compra por categoría',
      items: [0, 1, 2, 3].map((index) => ({
        imageUrl: sampleImage(20 + index * 70, `Categoría ${index + 1}`),
        caption: `Categoría ${index + 1}`,
        href: '/store',
      })),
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
      {
        kind: 'items',
        key: 'images',
        label: 'Imágenes',
        itemLabel: 'Imagen',
        min: 2,
        max: 12,
        fields: [
          { kind: 'image', key: 'imageUrl', label: 'Imagen' },
          { kind: 'text', key: 'alt', label: 'Descripción' },
        ],
      },
    ],
    defaults: () => ({
      heading: 'Galería',
      columns: '3',
      images: [0, 1, 2, 3, 4, 5].map((index) => ({
        imageUrl: sampleImage(index * 55, `Foto ${index + 1}`),
        alt: `Foto ${index + 1}`,
      })),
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
      PHOTO_CHANGE_FIELD,
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'select', key: 'source', label: 'Productos', options: PRODUCT_SOURCES },
      { kind: 'number', key: 'limit', label: 'Cantidad', min: 1, max: 24 },
      { kind: 'number', key: 'perPage', label: 'Productos por página', min: 4, max: 24 },
      { kind: 'products', key: 'products', label: 'Productos', max: 24 },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
      { kind: 'link', key: 'buttonHref', label: 'Enlace del botón' },
    ],
    defaults: () => ({ photoChange: 'fade',
      heading: 'Más vendidos',
      source: 'featured',
      limit: 8,
      perPage: 8,
      products: [],
      buttonLabel: 'Ver todo',
      buttonHref: '/store',
    }),
    sizes: TITLE_TEXT,
  },
  {
    id: 'shop',
    group: 'products',
    label: 'Tienda con filtros',
    description: 'Los filtros a un lado (buscar, categoría, tipo, marca y variante) y los productos al otro, con variante, cantidad, me gusta y carrito.',
    icon: 'SlidersHorizontal',
    fields: [
      PHOTO_CHANGE_FIELD,
      { kind: 'text', key: 'heading', label: 'Título' },
    ],
    defaults: () => ({ photoChange: 'fade', heading: 'Toda la tienda' }),
    sizes: TITLE_TEXT,
  },
  {
    id: 'product-carousel',
    group: 'products',
    label: 'Carrusel de productos',
    description: 'Una fila de productos que se recorre de lado, con un botón para ver todos.',
    icon: 'GalleryHorizontalEnd',
    fields: [
      PHOTO_CHANGE_FIELD,
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'select', key: 'source', label: 'Productos', options: PRODUCT_SOURCES },
      { kind: 'number', key: 'limit', label: 'Cantidad', min: 2, max: 24 },
      { kind: 'products', key: 'products', label: 'Productos', max: 24 },
      { kind: 'text', key: 'buttonLabel', label: 'Texto del botón' },
      { kind: 'link', key: 'buttonHref', label: 'Enlace del botón' },
    ],
    defaults: () => ({ photoChange: 'fade',
      heading: 'Novedades',
      source: 'new',
      limit: 8,
      products: [],
      buttonLabel: 'Ver todo',
      buttonHref: '/store',
    }),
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
      {
        kind: 'id',
        key: 'productId',
        label: 'Producto',
        hint: 'El id del producto en el catálogo; la vista previa muestra uno de muestra.',
      },
      { kind: 'image', key: 'imageUrl', label: 'Imagen del producto' },
    ],
    defaults: () => ({ heading: 'El favorito de la temporada', productId: '', imageUrl: '' }),
    sizes: { ...TITLE_TEXT, buttons: 'medium' },
  },
  {
    id: 'contact',
    group: 'other',
    label: 'Contacto',
    description: 'Cómo encontrarte: WhatsApp, teléfono, correo, dirección y horario.',
    icon: 'Phone',
    fields: [
      { kind: 'text', key: 'heading', label: 'Título' },
      { kind: 'textarea', key: 'body', label: 'Texto', hint: 'Cada línea es un párrafo.' },
      { kind: 'link', key: 'whatsapp', label: 'WhatsApp', hint: 'https://wa.me/ con tu código de país y tu número.' },
      { kind: 'text', key: 'phone', label: 'Teléfono' },
      { kind: 'text', key: 'email', label: 'Correo' },
      { kind: 'text', key: 'address', label: 'Dirección' },
      { kind: 'text', key: 'hours', label: 'Horario' },
    ],
    defaults: () => ({ heading: 'Contáctanos', body: 'Escríbenos y te respondemos lo antes posible.', whatsapp: '', phone: '', email: '', address: '', hours: '' }),
    sizes: TITLE_TEXT,
  },
];

/** Las columnas de enlaces del footer. */
export const FOOTER_LINK_FIELDS = ['infoLinks', 'aboutLinks', 'policyLinks'] as const;

/** Toda sección menos el header y el footer elige su ancho; nace con márgenes. */
const WIDTH_FIELD: SectionField = {
  kind: 'select',
  key: 'width',
  label: 'Ancho',
  options: [
    { label: 'Con márgenes', value: 'contained' },
    { label: 'Ancho completo', value: 'full' },
  ],
};

/** A ancho completo se elige además si queda separada de lo de arriba y de lo de abajo. */
const SPACE_FIELDS: readonly SectionField[] = [
  { kind: 'toggle', key: 'spaceTop', label: 'Separación arriba', showWhen: { key: 'width', equals: 'full' } },
  { kind: 'toggle', key: 'spaceBottom', label: 'Separación abajo', showWhen: { key: 'width', equals: 'full' } },
];

/** Las que suelen ir de primeras nacen pegadas a lo de arriba: al header. */
const STARTS_FLUSH: readonly SectionTypeId[] = ['announcement', 'carousel'];

const ANIMATIONS: SelectOption[] = [
  { label: 'Sin animación', value: 'none' },
  { label: 'Aparecer', value: 'fade' },
  { label: 'Subir', value: 'up' },
  { label: 'Acercar', value: 'zoom' },
];

/** Cómo llega la sección al desplazarse; el anuncio además puede correr como marquesina. */
const animationField = (type: SectionTypeId): SectionField => ({
  kind: 'select',
  key: 'animation',
  label: 'Animación',
  options: type === 'announcement' ? [{ label: 'Marquesina', value: 'marquee' }, ...ANIMATIONS] : ANIMATIONS,
});

/** La de fábrica: el carrusel ya se mueve solo. */
const startingAnimation = (type: SectionTypeId): string => (type === 'announcement' ? 'marquee' : type === 'carousel' ? 'none' : 'up');

export const SECTION_TYPES: readonly SectionType[] = BASE_SECTION_TYPES.map((type) =>
  type.pinned
    ? type
    : {
        ...type,
        fields: [WIDTH_FIELD, ...SPACE_FIELDS, animationField(type.id), ...type.fields],
        defaults: () => ({ width: 'contained', spaceTop: !STARTS_FLUSH.includes(type.id), spaceBottom: true, animation: startingAnimation(type.id), ...type.defaults() }),
      },
);

const TYPES = new Map(SECTION_TYPES.map((type) => [type.id, type]));

export const sectionType = (id: string): SectionType | undefined => TYPES.get(id as SectionTypeId);

/** Lo que el diseño dice del botón flotante del chat; `null` si está apagado. Sin logo propio, el del header. */
export function storeChat(sections: readonly StoreSection[]): { readonly title: string; readonly subtitle: string; readonly logo: string } | null {
  const chat = sections.find((section) => section.type === 'chat');
  if (chat && !chat.visible) return null;
  const header = sections.find((section) => section.type === 'header')?.settings;
  const text = (value: unknown): string => (typeof value === 'string' ? value.trim() : '');
  const brand = text(header?.['brand']);
  return {
    title: text(chat?.settings['title']) || (brand ? `Soporte ${brand}` : 'Soporte'),
    subtitle: text(chat?.settings['subtitle']),
    logo: text(chat?.settings['logoUrl']) || text(header?.['logoUrl']),
  };
}

export function createSection(type: SectionTypeId, id: string): StoreSection {
  const definition = TYPES.get(type);
  if (!definition) throw new Error(`Unknown section type "${type}".`);
  return sanitizeSection({ id, type, visible: true, settings: definition.defaults() })!;
}

/** Lo que se lee de una sección en su tarjeta: su título, o el nombre de su tipo. */
export function sectionSummary(section: StoreSection): string {
  // El header y el footer se nombran por lo que son, no por el título de lo que llevan dentro.
  const heading = sectionType(section.type)?.pinned ? undefined : section.settings['heading'];
  return typeof heading === 'string' && heading.trim()
    ? heading.trim()
    : (sectionType(section.type)?.label ?? section.type);
}

const SECTION_ID = /^[A-Za-z0-9_-]{1,64}$/;

const text = (value: unknown, max: number): string | undefined =>
  typeof value === 'string' ? value.slice(0, max) : undefined;

/** Una foto que aún no está en un almacenamiento: su dirección solo sirve en la página que la creó. */
export const isTemporaryImage = (value: unknown): boolean =>
  typeof value === 'string' && /^blob:https?:\/\/[^\s]+$/i.test(value);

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

/** Las rutas en español de antes a las de ahora (la de Novedades depende de la página y la resuelve el header). */
const LEGACY_LINKS: ReadonlyMap<string, string> = new Map([
  ['/tienda', '/store'],
  ['/nosotros', '/about'],
]);

/** Lo de una imagen, más `#ancla` y `mailto:`. */
function safeLink(value: unknown): string | undefined {
  if (typeof value !== 'string') return undefined;
  if (value === '') return '';
  const link = LEGACY_LINKS.get(value) ?? value;
  return isSafePath(link) ||
    /^#[A-Za-z][A-Za-z0-9_-]{0,64}$/.test(link) ||
    /^mailto:[^\s]+$/i.test(link)
    ? link
    : '';
}

function itemValue(field: ItemField, value: unknown): string {
  if (field.kind === 'image') return safeImage(value) ?? '';
  if (field.kind === 'link') return safeLink(value) ?? '';
  if (field.kind === 'select') return field.options.some((option) => option.value === value) ? String(value) : '';
  return text(value, field.kind === 'textarea' ? MAX_BODY : MAX_TEXT) ?? '';
}

function fieldValue(
  field: SectionField,
  value: unknown,
  fallback: SettingValue | undefined,
): SettingValue | undefined {
  switch (field.kind) {
    case 'text':
      return text(value, MAX_TEXT) ?? fallback;
    case 'textarea':
      return text(value, MAX_BODY) ?? fallback;
    case 'id':
      return typeof value === 'string'
        ? value === '' || SECTION_ID.test(value)
          ? value
          : ''
        : fallback;
    case 'image':
      return safeImage(value) ?? fallback;
    case 'link':
      return safeLink(value) ?? fallback;
    case 'toggle':
      return typeof value === 'boolean' ? value : fallback;
    case 'select':
      return typeof value === 'string' && field.options.some((option) => option.value === value)
        ? value
        : fallback;
    case 'number':
      return typeof value === 'number' && Number.isFinite(value)
        ? Math.min(field.max, Math.max(field.min, Math.round(value)))
        : fallback;
    case 'items': {
      const source = Array.isArray(value) ? value : Array.isArray(fallback) ? fallback : [];
      const withImages =
        field.key !== 'slides' && field.fields.some((itemField) => itemField.kind === 'image');
      const claimed = new Set<string>();
      const items = source.slice(0, field.max).map((item: unknown) => {
        const stored = (typeof item === 'object' && item !== null ? item : {}) as Record<
          string,
          unknown
        >;
        const clean = Object.fromEntries(
          field.fields.map((itemField) => [
            itemField.key,
            itemValue(itemField, stored[itemField.key]),
          ]),
        );
        const id = stored['__frameId'];
        if (
          withImages &&
          typeof id === 'string' &&
          /^[A-Za-z0-9_-]{1,40}$/.test(id) &&
          !claimed.has(id)
        ) {
          clean['__frameId'] = id;
          claimed.add(id);
        }
        return clean;
      });
      const blank = Object.fromEntries(field.fields.map((itemField) => [itemField.key, '']));
      while (items.length < field.min) items.push({ ...blank });
      if (withImages)
        for (const item of items) {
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
        const stored = (typeof product === 'object' && product !== null ? product : {}) as Record<
          string,
          unknown
        >;
        const price =
          stored['price'] === ''
            ? ''
            : typeof stored['price'] === 'string' && /^\d{1,8}(?:\.\d{1,2})?$/.test(stored['price'])
              ? stored['price']
              : '0.00';
        const imageUrl = safeImage(stored['imageUrl']);
        return {
          name: text(stored['name'], MAX_TEXT) ?? '',
          price,
          ...(imageUrl ? { imageUrl } : {}),
        };
      });
    }
  }
}

function sanitizeFraming(
  stored: unknown,
  settings: SectionSettings,
  definition: SectionType,
): ImageFraming | undefined {
  if (typeof stored !== 'object' || stored === null || Array.isArray(stored)) return undefined;
  const imageValues = new Set<string>();
  const itemKeys = new Set<string>();
  for (const field of definition.fields) {
    const value = settings[field.key];
    if (field.kind === 'image' && typeof value === 'string') imageValues.add(value);
    else if (field.kind === 'items' && Array.isArray(value)) {
      const imageKeys = field.fields
        .filter((itemField) => itemField.kind === 'image')
        .map((itemField) => itemField.key);
      for (const item of value)
        for (const key of imageKeys)
          if (typeof item[key] === 'string' && safeImage(item[key])) {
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
    if (
      (!itemKeys.has(url) && (!imageValues.has(url) || !safeImage(url))) ||
      typeof value !== 'object' ||
      value === null ||
      Array.isArray(value)
    )
      continue;
    const entry = value as Record<string, unknown>;
    const modes: Partial<Record<'desktop' | 'mobile', ImageFocus>> = {};
    for (const mode of ['desktop', 'mobile'] as const) {
      const point = entry[mode];
      if (typeof point !== 'object' || point === null || Array.isArray(point)) continue;
      const { x, y } = point as Record<string, unknown>;
      if (
        typeof x !== 'number' ||
        !Number.isFinite(x) ||
        typeof y !== 'number' ||
        !Number.isFinite(y)
      )
        continue;
      modes[mode] = {
        x: Math.max(0, Math.min(100, Math.round(x))),
        y: Math.max(0, Math.min(100, Math.round(y))),
      };
    }
    if (Object.keys(modes).length) result[url] = modes;
  }
  return Object.keys(result).length ? result : undefined;
}

function sanitizeSection(stored: unknown): StoreSection | undefined {
  if (typeof stored !== 'object' || stored === null) return undefined;
  const { id, type, visible, settings, colors, sizes, mobileSizes, framing, pageId } = stored as Record<string, unknown>;
  const definition = typeof type === 'string' ? sectionType(type) : undefined;
  if (!definition || typeof id !== 'string' || !SECTION_ID.test(id)) return undefined;
  const given = socialAsList(definition.id, announcementAsList(definition.id, (typeof settings === 'object' && settings !== null ? settings : {}) as Record<string, unknown>));
  const defaults = definition.defaults();
  const clean: Record<string, SettingValue> = {};
  for (const field of definition.fields) {
    const value = fieldValue(field, given[field.key], defaults[field.key]);
    if (value !== undefined) clean[field.key] = value;
  }
  const own = sanitizeSectionColors(colors);
  const chosenSizes = sanitizeSectionSizes(definition, sizes);
  const chosenMobileSizes = sanitizeSectionSizes(definition, mobileSizes);
  const chosenFraming = sanitizeFraming(framing, clean, definition);
  return {
    id,
    type: definition.id,
    ...(typeof pageId === 'string' && pageId !== 'home' && !definition.pinned && SECTION_ID.test(pageId) ? { pageId } : {}),
    visible: typeof visible === 'boolean' ? visible : true,
    settings: clean,
    ...(own ? { colors: own } : {}),
    ...(chosenSizes ? { sizes: chosenSizes } : {}),
    ...(chosenMobileSizes ? { mobileSizes: chosenMobileSizes } : {}),
    ...(chosenFraming ? { framing: chosenFraming } : {}),
  };
}

/** El anuncio guardado tenía un solo aviso en tres ajustes; hoy es el primero de la lista. */
function announcementAsList(type: SectionTypeId, settings: Record<string, unknown>): Record<string, unknown> {
  const { message, linkLabel, linkHref, messages } = settings;
  if (type !== 'announcement' || Array.isArray(messages) || (message === undefined && linkLabel === undefined)) return settings;
  return { ...settings, messages: [{ message, linkLabel, linkHref }] };
}

/** Lo guardado con un campo por red es hoy la lista; si alguna tenía dirección, «Síguenos» sigue encendido. */
function socialAsList(type: SectionTypeId, settings: Record<string, unknown>): Record<string, unknown> {
  if (type !== 'footer' || Array.isArray(settings['socialLinks'])) return settings;
  const socialLinks = SOCIAL_NETWORKS.flatMap(({ value }) => (typeof settings[value] === 'string' && settings[value] ? [{ network: value, href: settings[value] }] : []));
  return socialLinks.length ? { ...settings, showSocial: true, socialLinks } : settings;
}

/** Los tamaños guardados que su tipo tiene y que están entre las opciones del rol, o ninguno. */
function sanitizeSectionSizes(definition: SectionType, stored: unknown): SectionSizes | undefined {
  const given = (typeof stored === 'object' && stored !== null ? stored : {}) as Record<
    string,
    unknown
  >;
  const roles = (Object.keys(definition.sizes) as SizeRole[]).filter((role) =>
    SIZE_ROLES[role].options.some((option) => option.value === given[role]),
  );
  return roles.length > 0
    ? (Object.fromEntries(roles.map((role) => [role, given[role]])) as SectionSizes)
    : undefined;
}

/** El tamaño de un rol en una sección: el elegido o el de fábrica de su tipo. */
export function sectionSize(
  section: Pick<StoreSection, 'type' | 'sizes'>,
  role: SizeRole,
): string | undefined {
  return section.sizes?.[role] ?? sectionType(section.type)?.sizes[role];
}

/** El valor CSS del tamaño de un rol: un token de tipografía o un alto. */
function sizeValue(role: SizeRole, size: string): string {
  if (role === 'buttons') return `calc(${BUTTON_HEIGHTS[size] ?? BUTTON_HEIGHTS['medium']}rem * var(--sa-ui-button-scale, 1))`;
  if (role === 'logo') return `${LOGO_HEIGHTS[size] ?? LOGO_HEIGHTS['md']}rem`;
  return `var(--font-size-${size})`;
}

/** Las variables CSS con los tamaños de cada rol de la sección; los elegidos para móvil van aparte, con `-mobile`. */
export function sectionSizeVariables(
  section: Pick<StoreSection, 'type' | 'sizes' | 'mobileSizes'> & Partial<Pick<StoreSection, 'settings'>>,
): Record<string, string> {
  const roles = Object.keys(sectionType(section.type)?.sizes ?? {}) as SizeRole[];
  const zoom = Number(section.settings?.['zoom']) || 100;
  const entries = Object.fromEntries(
    roles.flatMap((role) => {
      const mobile = section.mobileSizes?.[role];
      const variable = SIZE_ROLES[role].variable;
      return [
        [variable, sizeValue(role, sectionSize(section, role) ?? '')],
        ...(mobile ? [[`${variable}-mobile`, sizeValue(role, mobile)]] : []),
      ];
    }),
  );
  return zoom > 100 ? { ...entries, '--frame-zoom': String(zoom / 100) } : entries;
}

/**
 * El documento como se guarda: en lugar de cada foto temporal, que nadie más podría ver, la imagen que reemplazó
 * (`replaced`, por la dirección de la foto), o ninguna.
 */
export function withoutTemporaryImages(
  design: StoreDesign,
  replaced: ReadonlyMap<string, string>,
): StoreDesign {
  const clean = <T>(value: T): T | string =>
    isTemporaryImage(value) ? (replaced.get(String(value)) ?? '') : value;
  const sections = design.sections.map((section) => {
    const temporaryKeys = new Set<string>();
    for (const field of sectionType(section.type)?.fields ?? []) {
      const value = section.settings[field.key];
      if (!Array.isArray(value)) continue;
      if (field.kind === 'items') {
        const images = field.fields.filter((item) => item.kind === 'image');
        for (const item of value)
          for (const image of images) {
            if (item['__frameId'] && isTemporaryImage(item[image.key]))
              temporaryKeys.add(itemFramingKey(field.key, item, image.key));
          }
      } else if (field.kind === 'products') {
        value.forEach((item, index) => {
          if (isTemporaryImage(item['imageUrl'])) temporaryKeys.add(`product:${index}`);
        });
      }
    }
    return {
      ...section,
      ...(section.framing
        ? {
            framing: Object.fromEntries(
              Object.entries(section.framing).filter(
                ([url]) => !isTemporaryImage(url) && !temporaryKeys.has(url),
              ),
            ),
          }
        : {}),
      settings: Object.fromEntries(
        Object.entries(section.settings).map(([key, value]) => [
          key,
          Array.isArray(value)
            ? (value as readonly SectionItem[]).map((item) =>
                Object.fromEntries(
                  Object.entries(item).map(([itemKey, text]) => [itemKey, clean(text)]),
                ),
              )
            : clean(value),
        ]),
      ),
    };
  });
  return { ...design, sections };
}

const NEWSLETTER_DEFAULTS: Readonly<Record<string, string>> = { heading: 'Únete a la lista', body: 'Novedades y descuentos, una vez al mes.' };

/** Los enlaces de fábrica de una sección nueva (el anuncio y las columnas del footer), apuntando a donde esas páginas están hoy. */
export function withCurrentRoutes(settings: SectionSettings, pages: readonly StorePage[]): SectionSettings {
  const routes = new Map(DEFAULT_PAGES.map((factory) => [`/${factory.slug}`, `/${pages.find((page) => page.id === factory.id)?.slug ?? factory.slug}`]));
  const current = (href: unknown): string => routes.get(String(href)) ?? String(href);
  const messages = settings['messages'];
  const columns = FOOTER_LINK_FIELDS.flatMap((key) => {
    const links = settings[key];
    return Array.isArray(links) ? [[key, (links as readonly SectionItem[]).map((link) => ({ ...link, href: current(link['href']) }))]] : [];
  });
  const announced = Array.isArray(messages) ? { messages: (messages as readonly SectionItem[]).map((entry) => ({ ...entry, linkHref: current(entry['linkHref']) })) } : {};
  return { ...settings, ...announced, ...Object.fromEntries(columns) };
}

/** El boletín era un bloque suelto y hoy es parte del footer: el guardado pasa a serlo, con la marca del header. Si ya hay footer, sobra. */
function newsletterAsFooter(sections: readonly unknown[], pages: readonly StorePage[]): readonly unknown[] {
  const entries = sections.map((entry) => (typeof entry === 'object' && entry !== null ? entry : {}) as Record<string, unknown>);
  const hasFooter = entries.some((entry) => entry['type'] === 'footer');
  const header = entries.find((entry) => entry['type'] === 'header')?.['settings'] as Record<string, unknown> | undefined;
  return entries.flatMap((entry) => {
    if (entry['type'] !== 'newsletter') return [entry];
    if (hasFooter) return [];
    const identity = header ? { brand: header['brand'], logoUrl: header['logoUrl'] } : {};
    // Los textos de fábrica del boletín suelto dan paso a los del footer; lo escrito a mano se queda.
    const own = Object.entries((entry['settings'] ?? {}) as Record<string, unknown>).filter(([key, value]) => NEWSLETTER_DEFAULTS[key] !== value);
    const links = withCurrentRoutes(sectionType('footer')!.defaults(), pages);
    const columns = Object.fromEntries(FOOTER_LINK_FIELDS.map((key) => [key, links[key]]));
    return [{ ...entry, type: 'footer', settings: { ...columns, ...identity, ...Object.fromEntries(own) } }];
  });
}

/** Deja solo lo válido: tipos conocidos, ids únicos, campos de su tipo con valores en sus límites, colores de la paleta, y los tipos `pinned` una sola vez, arriba o abajo del todo. */
export function sanitizeStoreDesign(stored: unknown): StoreDesign {
  const { sections, theme, pages: storedPages } = (
    typeof stored === 'object' && stored !== null ? stored : {}
  ) as Record<string, unknown>;
  const pages = sanitizePages(storedPages);
  const seen = new Set<string>();
  const top: StoreSection[] = [];
  const bottom: StoreSection[] = [];
  const clean: StoreSection[] = [];
  for (const entry of newsletterAsFooter(Array.isArray(sections) ? sections : [], pages)) {
    const section = sanitizeSection(entry);
    if (!section || seen.has(section.id)) continue;
    const pinned = sectionType(section.type)?.pinned;
    const target = pinned === 'top' ? top : pinned === 'bottom' ? bottom : clean;
    if (pinned && target.some((other) => other.type === section.type)) continue;
    seen.add(section.id);
    target.push(section);
  }
  // Un diseño de antes no tiene la sección del chat: entra encendida, al final, si cabe sin quitar otra. Sin ella la
  // tienda muestra el chat igual.
  if ((top.length || bottom.length) && !bottom.some((section) => section.type === 'chat') && top.length + clean.length + bottom.length < MAX_SECTIONS) {
    bottom.push(createSection('chat', seen.has('chat') ? 'chat-widget' : 'chat'));
  }
  bottom.sort((first, second) => Number(first.type === 'chat') - Number(second.type === 'chat'));
  // Las rutas en español de antes apuntan a la página de Novedades con la ruta que tiene ahora (la de fábrica o la que se le puso).
  const newsRoute = `/${pages.find((page) => page.id === 'news')?.slug ?? 'new-arrivals'}`;
  const legacyRoutes: Readonly<Record<string, string>> = {
    Inicio: '/home',
    Novedades: newsRoute,
    '/novedades': newsRoute,
    // El enlace `/news` de antes sigue a Novedades, salvo que otra página se llame `news` a propósito.
    ...(pages.some((page) => page.slug === 'news') ? {} : { '/news': newsRoute }),
    Tienda: '/store',
    '/tienda': '/store',
    Nosotros: '/about',
    '/nosotros': '/about',
  };
  // El límite recorta las de en medio: el header y el footer nunca se pierden.
  const normalized = [...top, ...clean.slice(0, MAX_SECTIONS - top.length - bottom.length), ...bottom].map((section) => {
    const valid = !section.pageId || pages.some((page) => page.id === section.pageId)
      ? section
      : (({ pageId: _orphan, ...home }) => home)(section);
    if (valid.type !== 'header') return valid;
    const links = valid.settings['links'];
    if (!Array.isArray(links)) return valid;
    return {
      ...valid,
      settings: {
        ...valid.settings,
        links: links.map((item) => {
          const label = item['label'] ?? '';
          const href = item['href'] ?? '';
          return { ...item, href: legacyRoutes[href] || href || legacyRoutes[label] || '' };
        }),
      },
    };
  });
  return {
    version: STORE_DESIGN_VERSION,
    pages,
    theme: sanitizeStoreTheme(theme),
    sections: normalized,
  };
}
