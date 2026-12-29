import { pendingFrom } from '@shared/utils/skeleton-rows'; // uis(table)
import { asRef, inputsOf, snippet, type UiProps } from './ui-system.code';

/** Qué token de la pestaña UI cambia a un componente (ver `core/design-preferences/README.md`). */
type UiToken = 'Tamaño de botones' | 'Radio de bordes' | 'Densidad' | 'Tamaño de fuente';

/**
 * Una forma de usar un componente: las propiedades con las que se pinta su vista previa y de las que
 * sale su código. Las variantes son solo del catálogo; no tienen nada que ver con los tokens de la
 * pestaña UI (radio, tamaño de botones, densidad, tamaño de fuente), que cambian por variables CSS.
 */
export interface UiVariant {
  readonly id: string;
  /** El nombre que lleva su chip (`xsmall`, `outlined`, `required variant="on"`…). */
  readonly label: string;
  /** El grupo en el que se pinta junto a otras variantes (`Tamaños`, `Severidades`…). */
  readonly group: string;
  readonly props: UiProps;
  /** Lo que recibe el componente de la vista previa: `props` sin los enlaces escritos a mano y con las referencias resueltas. */
  readonly inputs: Readonly<Record<string, unknown>>;
  /** El texto que va dentro del componente (un separador con texto, o el texto de un botón que lleva el tooltip). */
  readonly text?: string;
  /** Clases de la caja que envuelve la vista previa de esta variante. */
  readonly boxClass?: string;
  /** Código escrito a mano para lo que no es una etiqueta (un toast se muestra desde el código); si depende de las propiedades (el modo), una función de ellas. */
  readonly code?: string | ((props: UiProps) => string);
}

/** Un interruptor del catálogo que cambia el modal o el panel que se abre (y su código). */
export interface UiOption {
  readonly id: string;
  readonly label: string;
  /** La propiedad que cambia; sin ella, el interruptor solo muestra u oculta una zona. */
  readonly prop?: string;
  /** El valor de la propiedad cuando el interruptor no está como empieza. */
  readonly on?: string | number | boolean;
  readonly off?: string | number | boolean;
  readonly startsOn?: boolean;
  /** El grupo de variantes en el que se ve el interruptor, y el único al que le cuenta; sin él, se ve en todos. */
  readonly section?: string;
  /** Las variantes (por id) a las que les cambia algo; con otra elegida, el interruptor no se ve ni cuenta. Sin él, vale para todas las del grupo. */
  readonly appliesTo?: readonly string[];
}

export interface UiComponentEntry {
  readonly id: string;
  readonly label: string;
  readonly selector: string;
  /** La etiqueta que sale en el código cuando no es el selector (el tooltip se escribe sobre otro componente). */
  readonly tag?: string;
  readonly description: string;
  /** Los tokens que lo cambian; vacío si no depende de ninguno. */
  readonly affects: readonly UiToken[];
  /** El uso mínimo; el código de cada variante sale de `variants`. */
  readonly code: string;
  readonly variants: readonly UiVariant[];
  /** Clases de la caja de cada vista previa, si el componente necesita un ancho. */
  readonly previewClass?: string;
  /** Propiedades que llevan todas las variantes en el código (el `[(visible)]` de un modal). */
  readonly baseProps?: UiProps;
  readonly options?: readonly UiOption[];
  /**
   * Verdadero cuando la tarjeta muestra una sección a la vez, como la documentación de PrimeNG: un selector con los grupos de variantes y,
   * debajo, solo la vista previa del que se elige. Esas vistas previas no llevan los defaults de la aplicación (cada una muestra solo lo suyo,
   * y tocarlas no cambia nada del proyecto).
   */
  readonly bySection?: boolean;
  /** La altura mínima de la caja del vista previa de esta tarjeta cuando sus secciones son más altas que las de las demás (`min-h-48`). */
  readonly boxMinHeight?: string;
  /** Las entradas del componente que el catálogo no muestra a propósito (plantillas, clases, nombres accesibles). */
  readonly notShown?: readonly string[];
  /** Verdadero cuando el componente aún no tiene vista previa en el catálogo: la tarjeta da su selector y cómo se usa. */
  readonly noPreview?: boolean;
  /** `ts` cuando el código no es una etiqueta. */
  readonly language?: 'html' | 'ts';
  /** El contenido proyectado que sale en el código, según las zonas que están activas. */
  readonly content?: (zones: ReadonlySet<string>) => string;
}

const variant = (id: string, group: string, props: UiProps, extra: Partial<UiVariant> = {}): UiVariant => ({ id, label: id, group, props, inputs: inputsOf(props), ...extra });

/** Una variante con su nombre propio (cuando el id no se lee bien en el chip). */
const named = (id: string, label: string, group: string, props: UiProps, extra: Partial<UiVariant> = {}): UiVariant => ({ id, label, group, props, inputs: inputsOf(props), ...extra });

const MODES = ['on', 'in', 'over'] as const;

const PLANS = [
  { label: 'Básico', value: 'basic' },
  { label: 'Pro', value: 'pro' },
  { label: 'Empresa', value: 'enterprise' },
];

const STATUSES = [
  { label: 'Abierto', value: 'open', icon: 'CircleDot', color: '#10b981' },
  { label: 'Pendiente', value: 'pending', icon: 'Clock', color: '#f59e0b' },
  { label: 'Cerrado', value: 'closed', icon: 'CircleMinus', color: '#6b7280' },
];

const AGENTS = [
  { label: 'Ana Pérez', value: 'ana', initials: 'AP', presence: 'online' },
  { label: 'Luis Gómez', value: 'luis', initials: 'LG', presence: 'busy' },
  { label: 'Marta Ruiz', value: 'marta', initials: 'MR', presence: 'away' },
];

const ACTIONS = [
  { id: 'edit', label: 'Editar', icon: 'Edit' },
  { id: 'copy', label: 'Copiar', icon: 'Copy' },
  { id: 'remove', label: 'Eliminar', icon: 'X' },
];

/** Una imagen cualquiera para el avatar: un SVG en línea, sin pedir nada a la red. */
const AVATAR_IMAGE = `data:image/svg+xml;utf8,${encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 40 40"><rect width="40" height="40" fill="#6366f1"/><circle cx="20" cy="16" r="7" fill="#fff"/><path d="M6 40c2-10 9-14 14-14s12 4 14 14z" fill="#fff"/></svg>')}`;

// uis:begin(table)
const TABLE_USERS = [
  { id: 1, name: 'Ana Pérez', email: 'ana@tienda.com', role: 'Administradora' },
  { id: 2, name: 'Luis Gómez', email: 'luis@tienda.com', role: 'Ventas' },
  { id: 3, name: 'Marta Ruiz', email: 'marta@tienda.com', role: 'Soporte' },
  { id: 4, name: 'Jorge Díaz', email: 'jorge@tienda.com', role: 'Ventas' },
];

const TABLE_COLUMNS = [
  { field: 'name', header: 'Nombre' },
  { field: 'email', header: 'Correo' },
  { field: 'role', header: 'Rol' },
];

/** Lo que tu API anuncia de cada fila antes de mandarla: el largo de cada palabra, nunca el texto. */
const TABLE_HINTS: Readonly<Record<string, number | string>> = {
  rows: 3,
  'rows:0:name': '190 270',
  'rows:0:email': '690 210',
  'rows:0:role': '760',
  'rows:1:name': '200 330',
  'rows:1:email': '710 210',
  'rows:1:role': '340',
  'rows:2:name': '290 220',
  'rows:2:email': '800 210',
  'rows:2:role': '410',
};
/** Las filas de la tabla mientras carga, con lo que mide cada dato: lo que hace `SkeletonRowsService.pending` con las pistas de tu API. */
const TABLE_PENDING = pendingFrom((key) => TABLE_HINTS[key] ?? null, 'rows', { name: 'Nombre', email: 'correo', role: 'Rol' }, 3);

/** Lo que llevan todas las tablas de ejemplo: los datos, las columnas y un ancho que entra en la tarjeta. */
const TABLE_BASE = { value: asRef('users', TABLE_USERS), columns: asRef('columns', TABLE_COLUMNS), dataKey: 'id', rows: 10, tableMinWidth: '0' } as const;
// uis:end

// uis:begin(section-nav)
const NAV_SECTIONS = [
  { id: 'profile', icon: 'User', title: 'Perfil' },
  { id: 'security', icon: 'Lock', title: 'Seguridad', summary: '2FA activo' },
  { id: 'notifications', icon: 'Bell', title: 'Notificaciones', summary: '3 canales' },
];
// uis:end

/** Una imagen de muestra en línea, con su degradado y su texto. */
const sampleImage = (hue: number, text: string, width = 800, height = 450): string =>
  `data:image/svg+xml;utf8,${encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}"><rect width="${width}" height="${height}" fill="hsl(${hue} 65% 52%)"/><text x="${width / 2}" y="${height / 2 + 15}" font-family="sans-serif" font-size="48" fill="#fff" text-anchor="middle">${text}</text></svg>`)}`;

const SAMPLE_PHOTO = sampleImage(220, 'Portada'); // uis(media-preview)
const CAROUSEL_IMAGES = [sampleImage(210, 'Imagen 1'), sampleImage(330, 'Imagen 2'), sampleImage(140, 'Imagen 3')]; // uis(carousel)
const CAROUSEL_SHAPES = [sampleImage(210, 'Horizontal', 1600, 700), sampleImage(330, 'Vertical', 700, 1000), sampleImage(140, 'Cuadrada', 900, 900)]; // uis(carousel)
const CAROUSEL_NARROW = [sampleImage(210, 'Teléfono 1', 600, 750), sampleImage(330, 'Teléfono 2', 600, 750), sampleImage(140, 'Teléfono 3', 600, 750)]; // uis(carousel)

// uis:begin(search)
const SEARCH_RESULTS = [
  { id: 'mug', title: 'Taza de cerámica', subtitle: 'Hogar', icon: 'Tag' },
  { id: 'lamp', title: 'Lámpara de escritorio', subtitle: 'Hogar', icon: 'Tag' },
  { id: 'backpack', title: 'Mochila urbana', subtitle: 'Accesorios', icon: 'Tag' },
];
/** Lo que contesta el buscador de ejemplo: tu función puede devolver una lista, una promesa o un observable. */
const searchProducts = (term: string) => SEARCH_RESULTS.filter((result) => `${result.title} ${result.subtitle}`.toLowerCase().includes(term.trim().toLowerCase()));
// uis:end

// uis:begin(timeline)
const TIMELINE_ITEMS = [
  { label: '2018', title: 'El primer taller', body: 'Una mesa y dos herramientas.' },
  { label: '2021', title: 'La primera tienda', body: 'Abrimos las puertas en el centro.' },
  { label: '2024', title: 'En línea', body: 'Ahora llegamos a todo el país.' },
];
// uis:end

// uis:begin(kpi-grid)
const KPIS = [
  { id: 'sales', label: 'Ventas', value: '$ 12,480.00', meta: '+12 % frente al mes pasado', live: true, icon: 'TrendingUp' },
  { id: 'orders', label: 'Pedidos', value: 86, meta: '4 por revisar', live: true, icon: 'Receipt' },
  { id: 'customers', label: 'Clientes', value: 312, meta: 'Registrados', icon: 'Users' },
] as const;
// uis:end
// uis:begin(donut)
const SEGMENTS = [
  { value: 48, color: 'var(--sa-primary-color)' },
  { value: 32, color: 'var(--color-amber-500)' },
  { value: 20, color: 'var(--color-cyan-500)' },
] as const;
// uis:end
// uis:begin(thread-find)
const THREAD = [
  { id: 1, text: 'Hola, ¿tienen envío a domicilio?' },
  { id: 2, text: 'Sí, enviamos a todo el país en 2 o 3 días.' },
  { id: 3, text: '¿Y el envío a domicilio cuánto cuesta?' },
] as const;
// uis:end
// uis:begin(site-header)
const SITE_LINKS = [
  { label: 'Novedades', href: '/novedades', active: true },
  { label: 'Tienda', href: '/store' },
  { label: 'Nosotros', href: '/nosotros' },
];
const SITE_ACTIONS = [
  { id: 'search', icon: 'Search', label: 'Buscar' },
  { id: 'account', icon: 'User', label: 'Tu cuenta' },
  { id: 'cart', icon: 'ShoppingCart', label: 'Carrito', count: 2 },
];
// uis:end

const TOAST_TEXTS: Readonly<Record<string, readonly [string, string]>> = {
  showSuccess: ['Guardado', 'Los cambios se guardaron.'],
  showInfo: ['Novedad', 'Hay una versión nueva disponible.'],
  showWarning: ['Atención', 'La sesión está por vencer.'],
  showError: ['No se pudo guardar', 'Inténtalo de nuevo en un momento.'],
  showSecondary: ['Recordatorio', 'Tienes una tarea pendiente.'],
  showContrast: ['Aviso', 'Este mensaje usa el estilo de contraste.'],
  showLoading: ['Procesando', 'Esto puede tardar unos segundos.'],
};

const toastVariant = (id: string, group: string, method: string, position?: string): UiVariant => {
  const [title, message] = TOAST_TEXTS[method];
  const call = `this.alerts.${method}('${title}', '${message}'${position ? `, undefined, undefined, '${position}'` : ''});`;
  return { id, label: id, group, props: { method, title, message, ...(position ? { position } : {}) }, inputs: {}, code: call };
};

const BUTTON_SIZES = ['xsmall', 'small', 'medium', 'high', 'large'] as const;
const BUTTON_SEVERITIES = ['primary', 'secondary', 'success', 'info', 'warn', 'help', 'danger', 'contrast'] as const;

/** El código de la contraseña con su ojo: el estado lo lleva quien usa el campo, igual que el login de la aplicación de referencia. */
function passwordCode(props: UiProps): string {
  const mode = props['variant'];
  return `<sa-input
  label="Contraseña"${typeof mode === 'string' ? `\n  variant="${mode}"` : ''}
  [type]="visible() ? 'text' : 'password'"
  [lucideIcon]="visible() ? 'EyeOff' : 'Eye'"
  iconPosition="right"
  [iconClickable]="true"
  (iconClick)="visible.set(!visible())"
/>`;
}

const previewContent = (zones: ReadonlySet<string>): string => (zones.has('long') ? 'Contenido largo que se desplaza…' : 'Contenido');

/**
 * Los componentes que el proyecto tiene, con lo que hace falta para usarlos: el selector, qué tokens
 * los afectan y todas sus variantes, cada una con su vista previa y su código. La vista previa está en
 * `ui-system.html`. Cada entrada va entre las marcas `uis:begin` y `uis:end`: el CLI deja solo las de los
 * componentes instalados (`sa add ui-system`). Al agregar un componente, agrégalo aquí y su `@case` allá.
 */
export const UI_COMPONENTS: readonly UiComponentEntry[] = [
  // uis:begin(icon)
  {
    id: 'icon',
    label: 'Icono',
    selector: 'sa-icon',
    description: 'Un icono de Lucide por su nombre; hereda el color del texto.',
    affects: ['Tamaño de fuente'],
    bySection: true,
    code: `<sa-icon name="Palette" size="24" />`,
    variants: [
      ...[16, 24, 32, 48].map((size) => named(`size-${size}`, `${size}`, 'Tamaños', { name: 'Palette', size })),
      ...[
        ['color-red', '#ef4444'],
        ['color-green', '#10b981'],
        ['color-indigo', '#6366f1'],
      ].map(([id, color]) => variant(id, 'Colores', { name: 'Star', size: 24, color })),
      variant('filled', 'Relleno', { name: 'Star', size: 24, color: '#f59e0b', filled: true }),
      named('fill-color', 'fillColor', 'Relleno', { name: 'Star', size: 24, color: '#b45309', fillColor: '#fde68a' }),
      variant('spin', 'Animado', { name: 'Loader', size: 24, spin: true }),
      named('extra-class', 'extraClass', 'Animado', { name: 'Bell', size: 24, extraClass: 'opacity-40' }),
      ...['CheckCircle', 'Search', 'User', 'Bell'].map((name) => named(`name-${name.toLowerCase()}`, name, 'Nombres', { name, size: 24 })),
    ],
  },
  // uis:end
  // uis:begin(button)
  {
    id: 'button',
    label: 'Botón',
    selector: 'sa-button',
    description: 'Acción principal, secundaria o de contorno, con icono, tamaños y estados.',
    affects: ['Tamaño de botones', 'Radio de bordes', 'Tamaño de fuente'],
    // `outlined` y `text` son la forma corta de `variant`; el resto son clases, nombres accesibles o atributos del enlace.
    bySection: true,
    notShown: ['outlined', 'text', 'type', 'form', 'target', 'rel', 'ariaControls', 'ariaExpanded', 'ariaPressed', 'ariaKeyShortcuts', 'ariaCurrent', 'styleClass', 'labelClass', 'badgeClass', 'iconExtraClass', 'trailingIconExtraClass', 'loadingIcon'],
    code: `<sa-button label="Guardar" icon="CheckCircle" size="medium" (onClick)="save()" />
<sa-button label="Cancelar" variant="outlined" />`,
    variants: [
      ...BUTTON_SIZES.map((size) => named(`size-${size}`, size, 'Tamaños', { label: size, size })),
      ...BUTTON_SEVERITIES.map((severity) => named(`severity-${severity}`, severity, 'Severidades', { label: severity, severity })),
      variant('outlined', 'Variantes', { label: 'Contorno', variant: 'outlined' }),
      variant('text', 'Variantes', { label: 'Texto', variant: 'text' }),
      variant('dashed', 'Variantes', { label: 'Punteado', variant: 'dashed' }),
      variant('raised', 'Variantes', { label: 'Elevado', raised: true }),
      ...BUTTON_SEVERITIES.map((severity) => named(`outlined-${severity}`, `outlined ${severity}`, 'Contorno por severidad', { label: severity, severity, variant: 'outlined' })),
      ...BUTTON_SEVERITIES.map((severity) => named(`text-${severity}`, `text ${severity}`, 'Texto por severidad', { label: severity, severity, variant: 'text' })),
      named('icon-left', 'icono a la izquierda', 'Iconos', { label: 'Guardar', icon: 'CheckCircle' }),
      named('icon-right', 'icono a la derecha', 'Iconos', { label: 'Siguiente', icon: 'ChevronRight', iconPos: 'right' }),
      named('icon-top', 'icono arriba', 'Iconos', { label: 'Inicio', icon: 'Home', iconPos: 'top' }),
      named('icon-bottom', 'icono abajo', 'Iconos', { label: 'Inicio', icon: 'Home', iconPos: 'bottom' }),
      named('icon-both', 'trailingIcon', 'Iconos', { label: 'Opciones', icon: 'Settings', trailingIcon: 'ChevronDown', trailingIconSize: 16, trailingIconColor: 'currentColor' }),
      named('icon-color', 'iconColor e iconSize', 'Iconos', { label: 'Favorito', icon: 'Star', iconSize: 20, iconColor: '#f59e0b', variant: 'outlined' }),
      named('icon-only', 'solo icono', 'Iconos', { icon: 'Plus', ariaLabel: 'Agregar' }),
      named('badge', 'con contador', 'Iconos', { label: 'Mensajes', badge: 3 }),
      ...BUTTON_SIZES.map((size) => named(`icon-only-${size}`, `solo icono ${size}`, 'Solo icono por tamaño', { icon: 'Plus', ariaLabel: 'Agregar', size })),
      variant('loading', 'Estados', { label: 'Guardando', loading: true }),
      variant('disabled', 'Estados', { label: 'Deshabilitado', disabled: true }),
      variant('selected', 'Estados', { label: 'Seleccionado', variant: 'text', selected: true }),
      named('link', 'href', 'Estados', { label: 'Como enlace', href: 'https://angular.dev', variant: 'outlined' }),
      named('rounded-lg', 'rounded="lg"', 'Forma', { label: 'Redondeado', rounded: 'lg' }),
      named('rounded-full', 'rounded="full"', 'Forma', { label: 'Píldora', rounded: 'full' }),
    ],
  },
  // uis:end
  // uis:begin(input)
  {
    id: 'input',
    label: 'Campo de texto',
    selector: 'sa-input',
    description: 'Un campo con etiqueta flotante, validación y tipos (texto, número, teléfono con banderas, precio, contraseña con ojo, etiquetas), en sus tres modos.',
    affects: ['Densidad', 'Tamaño de fuente'],
    bySection: true,
    boxMinHeight: 'min-h-64',
    // `showErrorMessage` solo cambia con un control inválido; el `id` lo pone quien lo usa.
    notShown: ['inputId', 'showErrorMessage'],
    code: `<sa-input label="Nombre" placeholder="Escribe aquí" [formControl]="name" />`,
    previewClass: 'w-64',
    variants: [
      ...MODES.map((mode) => named(`mode-${mode}`, `variant="${mode}"`, 'Modos', { label: 'Nombre', variant: mode })),
      named('type-text', 'text', 'Tipos', { label: 'Texto', type: 'text' }),
      named('type-email', 'email', 'Tipos', { label: 'Correo', type: 'email' }),
      named('type-password', 'password', 'Tipos', { label: 'Contraseña', type: 'password', lucideIcon: 'Eye', iconPosition: 'right', iconClickable: true }, { code: passwordCode }),
      named('type-number', 'number', 'Tipos', { label: 'Cantidad', type: 'number' }),
      named('type-tel', 'tel', 'Tipos', { label: 'Teléfono', type: 'tel' }),
      named('type-price', 'price', 'Tipos', { label: 'Precio', type: 'price' }),
      named('type-url', 'url', 'Tipos', { label: 'Sitio web', type: 'url' }),
      named('type-tags', 'isTagInput', 'Tipos', { label: 'Etiquetas', isTagInput: true }),
      named('required', 'required', 'Opciones del campo', { label: 'Nombre', required: true }),
      named('readonly', 'readonlyInput', 'Opciones del campo', { label: 'Nombre', value: 'Solo lectura', readonlyInput: true }),
      named('icon-left', 'icono a la izquierda', 'Opciones del campo', { label: 'Buscar', lucideIcon: 'Search' }),
      named('icon-right', 'icono a la derecha', 'Opciones del campo', { label: 'Buscar', lucideIcon: 'Search', iconPosition: 'right' }),
      named('stepper', 'showStepper', 'Opciones del campo', { label: 'Cantidad', type: 'number', showStepper: true, min: 0, max: 10 }),
      named('phone-picker', 'phoneCountryPicker', 'Opciones del campo', { label: 'Teléfono', type: 'tel', phoneCountryPicker: true }),
      named('placeholder', 'placeholder', 'Otras propiedades', { label: 'Nombre', placeholder: 'Escribe tu nombre' }),
      named('value', 'value', 'Otras propiedades', { label: 'Nombre', value: 'Ana Pérez' }),
      named('autocomplete', 'autocomplete', 'Otras propiedades', { label: 'Correo', type: 'email', autocomplete: 'email' }),
      named('maxlength', 'maxlength', 'Otras propiedades', { label: 'Código', maxlength: 6 }),
      named('inputmode', 'inputmode', 'Otras propiedades', { label: 'Código', inputmode: 'numeric' }),
      named('currency', 'currencySymbol', 'Otras propiedades', { label: 'Precio', type: 'price', currencySymbol: '€' }),
      named('step', 'step, min y max', 'Otras propiedades', { label: 'Cantidad', type: 'number', showStepper: true, step: 5, min: 0, max: 50 }),
      named('tag-placeholder', 'tagPlaceholder', 'Otras propiedades', { label: 'Etiquetas', isTagInput: true, tagPlaceholder: 'Agrega una etiqueta' }),
      named('icon-size', 'iconSize', 'Otras propiedades', { label: 'Buscar', lucideIcon: 'Search', iconSize: 22 }),
      named('phone-country', 'defaultCountryIso2', 'Otras propiedades', { label: 'Teléfono', type: 'tel', phoneCountryPicker: true, defaultCountryIso2: 'HN' }),
      named('input-class', 'inputClass', 'Otras propiedades', { label: 'Código', inputClass: 'text-center tracking-widest' }),
    ],
  },
  // uis:end
  // uis:begin(textarea)
  {
    id: 'textarea',
    label: 'Área de texto',
    selector: 'sa-textarea',
    description: 'Un campo de varias líneas que crece con el contenido, en sus tres modos.',
    affects: ['Densidad', 'Tamaño de fuente'],
    bySection: true,
    boxMinHeight: 'min-h-64',
    notShown: ['inputId', 'showErrorMessage'],
    code: `<sa-textarea label="Comentario" [rows]="2" [formControl]="comment" />`,
    previewClass: 'w-64',
    variants: [
      ...MODES.map((mode) => named(`mode-${mode}`, `variant="${mode}"`, 'Modos', { label: 'Comentario', variant: mode, rows: 2 })),
      named('required', 'required', 'Opciones del campo', { label: 'Comentario', rows: 2, required: true }),
      named('readonly', 'readonlyInput', 'Opciones del campo', { label: 'Comentario', rows: 2, value: 'Solo lectura', readonlyInput: true }),
      named('icon', 'icono a la izquierda', 'Opciones del campo', { label: 'Comentario', rows: 2, lucideIcon: 'Edit' }),
      named('icon-right', 'icono a la derecha', 'Opciones del campo', { label: 'Comentario', rows: 2, lucideIcon: 'Edit', iconPosition: 'right' }),
      named('rows', 'rows 4', 'Opciones del campo', { label: 'Comentario', rows: 4 }),
      named('fixed', 'autoResize apagado', 'Otras propiedades', { label: 'Comentario', rows: 3, autoResize: false }),
      named('placeholder', 'placeholder', 'Otras propiedades', { label: 'Comentario', rows: 2, placeholder: 'Escribe un comentario' }),
      named('value', 'value', 'Otras propiedades', { label: 'Comentario', rows: 2, value: 'Un texto ya escrito' }),
      named('autocomplete', 'autocomplete', 'Otras propiedades', { label: 'Dirección', rows: 2, autocomplete: 'street-address' }),
      named('maxlength', 'maxlength', 'Otras propiedades', { label: 'Comentario', rows: 2, maxlength: 40 }),
      named('icon-size', 'iconSize', 'Otras propiedades', { label: 'Comentario', rows: 2, lucideIcon: 'Edit', iconSize: 22 }),
    ],
  },
  // uis:end
  // uis:begin(checkbox)
  {
    id: 'checkbox',
    label: 'Casilla',
    selector: 'sa-checkbox',
    description: 'Una casilla de verificación que funciona con formularios.',
    affects: ['Tamaño de fuente'],
    bySection: true,
    // El `id` y la etiqueta externa dependen de quien la usa.
    notShown: ['inputId', 'ariaLabelledBy'],
    code: `<sa-checkbox ariaLabel="Acepto los términos" [formControl]="accepted" />`,
    variants: [
      variant('unchecked', 'Estados', { ariaLabel: 'Sin marcar' }, { code: `<sa-checkbox ariaLabel="Sin marcar" [formControl]="accepted" />` }),
      variant('checked', 'Estados', { ariaLabel: 'Marcada', checked: true }, { code: `accepted = new FormControl(true);\n\n<sa-checkbox ariaLabel="Marcada" [formControl]="accepted" />` }),
      variant('indeterminate', 'Estados', { ariaLabel: 'Indeterminada', indeterminate: true }, { code: `<sa-checkbox ariaLabel="Indeterminada" [indeterminate]="true" [formControl]="accepted" />` }),
      variant('disabled', 'Estados', { ariaLabel: 'Deshabilitada', disabled: true }, { code: `accepted = new FormControl({ value: false, disabled: true });\n\n<sa-checkbox ariaLabel="Deshabilitada" [formControl]="accepted" />` }),
      variant('disabled-checked', 'Estados', { ariaLabel: 'Deshabilitada y marcada', checked: true, disabled: true }, { code: `accepted = new FormControl({ value: true, disabled: true });\n\n<sa-checkbox ariaLabel="Deshabilitada y marcada" [formControl]="accepted" />` }),
    ],
  },
  // uis:end
  // uis:begin(toggle)
  {
    id: 'toggle',
    label: 'Interruptor',
    selector: 'sa-toggle',
    description: 'Un interruptor de encendido y apagado.',
    affects: ['Tamaño de fuente'],
    bySection: true,
    code: `<sa-toggle [checked]="enabled()" (changed)="enabled.set($event)" ariaLabel="Activar" />`,
    variants: [
      variant('off', 'Estados', { checked: false, ariaLabel: 'Apagado' }),
      variant('on', 'Estados', { checked: true, ariaLabel: 'Encendido' }),
      variant('disabled-off', 'Estados', { checked: false, disabled: true, ariaLabel: 'Apagado y deshabilitado' }),
      variant('disabled-on', 'Estados', { checked: true, disabled: true, ariaLabel: 'Encendido y deshabilitado' }),
    ],
  },
  // uis:end
  // uis:begin(select)
  {
    id: 'select',
    label: 'Selector',
    selector: 'sa-select',
    description: 'Una lista desplegable con búsqueda, selección múltiple y opciones con icono, color o avatar, en sus tres modos.',
    affects: ['Radio de bordes', 'Densidad', 'Tamaño de fuente'],
    bySection: true,
    boxMinHeight: 'min-h-64',
    // El `id`, el mensaje de error y la clase del panel dependen de quien lo usa.
    notShown: ['inputId', 'showErrorMessage', 'panelStyleClass', 'preferBelow'],
    code: `<sa-select label="Plan" [options]="plans" optionLabel="label" optionValue="value" [formControl]="plan" />`,
    previewClass: 'w-64',
    variants: (() => {
      const plans = { options: asRef('plans', PLANS), optionLabel: 'label', optionValue: 'value' };
      const statuses = { options: asRef('statuses', STATUSES), optionLabel: 'label', optionValue: 'value', optionIcon: 'icon', optionColor: 'color', searchable: false };
      const agents = { options: asRef('agents', AGENTS), optionLabel: 'label', optionValue: 'value', optionAvatar: 'initials', optionAvatarLabel: 'initials', optionPresence: 'presence' };
      return [
        ...MODES.map((mode) => named(`mode-${mode}`, `variant="${mode}"`, 'Modos', { label: 'Plan', variant: mode, ...plans })),
        named('required', 'required', 'Opciones del campo', { label: 'Plan', required: true, ...plans }),
        named('clearable', 'showClear', 'Opciones del campo', { label: 'Plan', showClear: true, ...plans }),
        named('multiple', 'multiselect', 'Opciones del campo', { label: 'Plan', multiselect: true, ...plans }),
        named('plain', 'searchable apagado', 'Opciones del campo', { label: 'Plan', searchable: false, ...plans }),
        named('icon', 'icono a la izquierda', 'Opciones del campo', { label: 'Plan', lucideIcon: 'Search', ...plans }),
        named('icon-right', 'icono a la derecha', 'Opciones del campo', { label: 'Plan', lucideIcon: 'Search', iconPosition: 'right', ...plans }),
        // El valor lo lleva el control (`[formControl]`), como en un formulario real: sin él un selector de solo lectura se vería vacío.
        named('readonly', 'readonlyInput', 'Opciones del campo', { label: 'Plan', readonlyInput: true, '[formControl]': 'plan', ...plans }),
        named('placeholder', 'placeholder', 'Otras propiedades', { placeholder: 'Elige un plan', ...plans }),
        named('interaction-disabled', 'interactionDisabled', 'Otras propiedades', { label: 'Plan', interactionDisabled: true, ...plans }),
        named('shape-dot', 'optionShape="dot"', 'Opciones con color', { label: 'Estado', optionShape: 'dot', ...statuses }),
        named('shape-chip', 'optionShape="chip"', 'Opciones con color', { label: 'Estado', optionShape: 'chip', ...statuses }),
        named('shape-bar', 'optionShape="bar"', 'Opciones con color', { label: 'Estado', optionShape: 'bar', ...statuses }),
        named('shape-swatch', 'optionShape="swatch"', 'Opciones con color', { label: 'Estado', optionShape: 'swatch', options: statuses.options, optionLabel: 'label', optionValue: 'value', optionColor: 'color', searchable: false }),
        named('shape-box', 'optionShape="box"', 'Opciones con color', { label: 'Estado', optionShape: 'box', ...statuses }),
        named('icon-only', 'hideOptionLabel', 'Opciones con color', { label: 'Estado', hideOptionLabel: true, optionIconSize: 18, accentColor: '#6366f1', ...statuses }),
        named('avatar', 'optionAvatar', 'Opciones con avatar', { label: 'Agente', ...agents }),
        named('avatar-rounded', 'optionAvatarShape="rounded"', 'Opciones con avatar', { label: 'Agente', optionAvatarShape: 'rounded', ...agents }),
      ];
    })(),
  },
  // uis:end
  // uis:begin(avatar)
  {
    id: 'avatar',
    label: 'Avatar',
    selector: 'sa-avatar',
    description: 'Una imagen o las iniciales de una persona, circular o con esquinas redondeadas, con su estado de presencia.',
    affects: [],
    bySection: true,
    // El texto alternativo y el icono y el fondo del punto de presencia salen del estado.
    notShown: ['alt', 'dotIconSize', 'dotBackground'],
    code: `<sa-avatar label="AB" [size]="40" />`,
    variants: [
      named('shape-circle', 'shape="circle"', 'Forma', { label: 'AB', size: 40 }),
      named('shape-rounded', 'shape="rounded"', 'Forma', { label: 'AB', size: 40, shape: 'rounded' }),
      named('image', 'imageUrl', 'Forma', { label: 'AB', size: 40, imageUrl: AVATAR_IMAGE }),
      named('image-rounded', 'imageUrl rounded', 'Forma', { label: 'AB', size: 40, imageUrl: AVATAR_IMAGE, shape: 'rounded' }),
      ...[24, 32, 40, 56, 80].map((size) => named(`size-${size}`, `${size}`, 'Tamaños', { label: 'AB', size })),
      named('css-size', 'cssSize', 'Tamaños', { label: 'AB', cssSize: '3.5rem' }),
      named('color', 'background', 'Colores', { label: 'CD', size: 40, background: '#6366f1' }),
      named('text-color', 'color y textClass', 'Colores', { label: 'CD', size: 40, background: '#fde68a', color: '#78350f', textClass: 'tracking-widest' }),
      ...['online', 'away', 'busy', 'invisible'].map((status) => named(`presence-${status}`, status, 'Presencia', { label: 'EF', size: 40, mode: 'presence', presenceStatus: status })),
      ...['online', 'busy'].map((status) => named(`presence-rounded-${status}`, `${status} rounded`, 'Presencia', { label: 'EF', size: 40, shape: 'rounded', mode: 'presence', presenceStatus: status })),
      named('presence-dot-size', 'dotSize', 'Presencia', { label: 'EF', size: 56, mode: 'presence', presenceStatus: 'online', dotSize: '1rem' }),
    ],
  },
  // uis:end
  // uis:begin(divider)
  {
    id: 'divider',
    label: 'Separador',
    selector: 'sa-divider',
    description: 'Una línea horizontal o vertical, sólida, punteada o de puntos, con texto opcional.',
    affects: [],
    bySection: true,
    boxMinHeight: 'min-h-64',
    code: `<sa-divider />`,
    variants: [
      ...(['solid', 'dashed', 'dotted'] as const).map((type) => named(`horizontal-${type}`, `${type}`, 'Horizontal', { layout: 'horizontal', type }, { boxClass: 'w-48' })),
      ...(['solid', 'dashed', 'dotted'] as const).flatMap((type) =>
        (['left', 'center', 'right'] as const).map((align) => named(type === 'solid' ? `text-${align}` : `${type}-text-${align}`, `${type} texto ${align}`, 'Con texto', { layout: 'horizontal', type, align }, { text: 'Texto', boxClass: 'w-48' })),
      ),
      ...(['solid', 'dashed', 'dotted'] as const).map((type) => named(`vertical-${type}`, `${type}`, 'Vertical', { layout: 'vertical', type }, { boxClass: 'h-12' })),
      ...(['top', 'center', 'bottom'] as const).map((align) => named(`vertical-text-${align}`, `texto ${align}`, 'Vertical con texto', { layout: 'vertical', type: 'solid', align }, { text: 'Texto', boxClass: 'h-24' })),
    ],
  },
  // uis:end
  // uis:begin(tooltip)
  {
    id: 'tooltip',
    label: 'Tooltip',
    selector: '[saTooltip]',
    tag: 'sa-button',
    description: 'Un texto flotante que aparece al pasar el cursor por cualquier elemento: sobre todo el botón (host) o solo sobre su texto.',
    affects: ['Radio de bordes', 'Tamaño de fuente'],
    bySection: true,
    code: `<sa-button label="Ayuda" saTooltip="Texto de ayuda" tooltipPosition="top" />`,
    variants: [...(['host', 'text'] as const).flatMap((anchor) =>
      (['top', 'bottom', 'left', 'right'] as const).map((position) =>
        anchor === 'host'
          ? named(`host-${position}`, `host · ${position}`, 'En todo el botón (host)', { label: 'Ayuda', variant: 'outlined', saTooltip: 'Texto de ayuda', tooltipPosition: position })
          : named(`text-${position}`, `texto · ${position}`, 'Solo en el texto del botón', { variant: 'outlined', tooltipPosition: position }, { text: 'Ayuda', code: `<sa-button variant="outlined">\n  <span saTooltip="Texto de ayuda" tooltipPosition="${position}">Ayuda</span>\n</sa-button>` }),
      ),
    ),
      named('host-delay', 'showDelay 300', 'Con retraso', { label: 'Ayuda', variant: 'outlined', saTooltip: 'Texto de ayuda', tooltipPosition: 'top', showDelay: 300 }),
    ],
  },
  // uis:end
  // uis:begin(modal)
  {
    id: 'modal',
    label: 'Modal',
    selector: 'sa-modal',
    description: 'Un diálogo sobre toda la página, con título, pie y cierre con Escape o al hacer clic fuera. El contenido pone su propio relleno, así la barra de desplazamiento queda en el borde.',
    affects: ['Densidad', 'Tamaño de fuente'],
    bySection: true,
    // La clase del consumidor.
    notShown: ['styleClass'],
    code: `<sa-modal [(visible)]="open" title="Título" flush>\n  <div class="p-5">Contenido</div>\n</sa-modal>`,
    baseProps: { '[(visible)]': 'open', title: 'Título', flush: true },
    variants: [
      named('width-24', 'width="24rem"', 'Tamaño', { width: '24rem' }),
      named('width-34', 'width="34rem"', 'Tamaño', { width: '34rem' }),
      named('width-48', 'width="48rem"', 'Tamaño', { width: '48rem' }),
      named('variant-default', 'variant="default"', 'Variante', { variant: 'default' }),
      named('preview', 'variant="preview"', 'Variante', { variant: 'preview' }),
    ],
    options: [
      { id: 'footer', label: 'Con pie', prop: 'showFooter', on: true, section: 'Tamaño' },
      { id: 'long', label: 'Contenido largo', section: 'Tamaño' },
      { id: 'closable', label: 'Botón de cerrar', prop: 'closable', on: true, off: false, startsOn: true, section: 'Variante' },
      { id: 'dismissableMask', label: 'Cierra al hacer clic fuera', prop: 'dismissableMask', on: true, off: false, startsOn: true, section: 'Variante' },
      { id: 'draggable', label: 'Se puede mover', prop: 'draggable', on: true, off: false, startsOn: true, section: 'Variante' },
      { id: 'resizable', label: 'Se puede redimensionar', prop: 'resizable', on: true, off: false, startsOn: true, section: 'Variante' },
      // El título solo lo tiene la variante `default`: con `preview` no hay dónde ponerles icono ni punto.
      { id: 'icon', label: 'Icono en el título', prop: 'titleIcon', on: 'User', section: 'Variante', appliesTo: ['variant-default'] },
      { id: 'dot', label: 'Punto de color en el título', prop: 'titleDotColor', on: '#10b981', section: 'Variante', appliesTo: ['variant-default'] },
    ],
    content: (zones) => [`<div class="p-5">${previewContent(zones)}</div>`, ...(zones.has('footer') ? ['<div modal-footer>…</div>'] : [])].join('\n'),
  },
  // uis:end
  // uis:begin(drawer)
  {
    id: 'drawer',
    label: 'Panel lateral',
    selector: 'sa-drawer',
    description: 'Un panel que entra por un lado y se pinta sobre toda la página, con cabecera, contenido y pie. El contenido pone su propio relleno, así la barra de desplazamiento queda en el borde.',
    affects: ['Tamaño de fuente'],
    bySection: true,
    // Las plantillas de la cabecera y del ícono de cierre, y la clase del consumidor. `contained` pide un contenedor propio.
    notShown: ['headerTemplate', 'closeIconTemplate', 'styleClass', 'contained', 'ariaModal'],
    code: `<sa-drawer [(visible)]="open" position="right" flush>\n  <div class="p-5">Contenido</div>\n</sa-drawer>`,
    baseProps: { '[(visible)]': 'open', ariaLabel: 'Panel de ejemplo', flush: true },
    variants: [
      ...(['left', 'right', 'top', 'bottom', 'full'] as const).map((position) => named(position, position, 'Posición', { position })),
      named('width-30', 'width="30rem"', 'Ancho', { position: 'right', width: '30rem' }),
      named('width-45', 'width="45rem"', 'Ancho', { position: 'right', width: '45rem' }),
    ],
    options: [
      { id: 'footer', label: 'Con pie', section: 'Posición' },
      { id: 'closable', label: 'Botón de cerrar', prop: 'closable', on: true, off: false, startsOn: true, section: 'Posición' },
      { id: 'dismissible', label: 'Cierra al hacer clic fuera', prop: 'dismissible', on: true, off: false, startsOn: true, section: 'Posición' },
      { id: 'closeOnEscape', label: 'Cierra con Escape', prop: 'closeOnEscape', on: true, off: false, startsOn: true, section: 'Posición' },
      { id: 'closeIcon', label: 'Icono de cierre propio', prop: 'closeIcon', on: 'ChevronRight', section: 'Posición' },
      { id: 'closeLabel', label: 'Nombre del cierre propio', prop: 'closeLabel', on: 'Volver', section: 'Posición' },
      { id: 'long', label: 'Contenido largo', section: 'Ancho' },
      { id: 'compact', label: 'Densidad compacta', prop: 'density', on: 'compact', section: 'Ancho' },
    ],
    content: (zones) => ['<h3 drawer-header>Título</h3>', `<div class="p-5">${previewContent(zones)}</div>`, ...(zones.has('footer') ? ['<sa-button drawer-footer label="Guardar" />'] : [])].join('\n'),
  },
  // uis:end
  // uis:begin(toast)
  {
    id: 'toast',
    label: 'Toast',
    selector: 'sa-toast',
    description: 'Avisos breves de cada tipo y en cada posición; se muestran con AlertService y se alojan en el layout.',
    affects: ['Tamaño de fuente'],
    bySection: true,
    language: 'ts',
    code: `private readonly alerts = inject(AlertService);

this.alerts.showSuccess('Guardado', 'Los cambios se guardaron.');`,
    variants: [
      toastVariant('success', 'Tipos', 'showSuccess'),
      toastVariant('info', 'Tipos', 'showInfo'),
      toastVariant('warning', 'Tipos', 'showWarning'),
      toastVariant('error', 'Tipos', 'showError'),
      toastVariant('secondary', 'Tipos', 'showSecondary'),
      toastVariant('contrast', 'Tipos', 'showContrast'),
      toastVariant('loading', 'Tipos', 'showLoading'),
      ...(['top-left', 'top-center', 'top-right', 'bottom-left', 'bottom-center', 'bottom-right', 'center'] as const).map((position) => toastVariant(`position-${position}`, 'Posición', 'showInfo', position)),
    ],
  },
  // uis:end
  // uis:begin(tabs)
  {
    id: 'tabs',
    label: 'Pestañas',
    selector: 'sa-tabs',
    description: 'Pestañas con desplazamiento y flechas cuando no caben, en dos estilos y dos tamaños, con iconos y contadores.',
    affects: ['Tamaño de fuente'],
    bySection: true,
    boxMinHeight: 'min-h-64',
    // El nombre accesible y la clase del texto de cada pestaña.
    notShown: ['ariaLabel', 'tabLabelClass'],
    code: `<sa-tabs [tabs]="tabs" [(active)]="active" ariaLabel="Secciones" />`,
    // Cada ejemplo lleva su propia pestaña activa (ver `ownActive` en `ui-system.ts`): elegir una no cambia las demás.
    variants: [
      named('default', 'variant="default"', 'Estilos', { variant: 'default', '[tabs]': 'tabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('pills', 'variant="pills"', 'Estilos', { variant: 'pills', '[tabs]': 'tabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('default-icons', 'default con iconos', 'Estilos', { variant: 'default', '[tabs]': 'iconTabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('pills-icons', 'pills con iconos', 'Estilos', { variant: 'pills', '[tabs]': 'iconTabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('size-default', 'size="default"', 'Tamaños', { size: 'default', '[tabs]': 'tabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('compact', 'size="compact"', 'Tamaños', { size: 'compact', '[tabs]': 'tabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('pills-default', 'pills + default', 'Tamaños', { variant: 'pills', size: 'default', '[tabs]': 'tabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('pills-compact', 'pills + compact', 'Tamaños', { variant: 'pills', size: 'compact', '[tabs]': 'tabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('size-default-icons', 'default con iconos', 'Tamaños', { size: 'default', '[tabs]': 'iconTabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('compact-icons', 'compact con iconos', 'Tamaños', { size: 'compact', '[tabs]': 'iconTabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('pills-default-icons', 'pills + default con iconos', 'Tamaños', { variant: 'pills', size: 'default', '[tabs]': 'iconTabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('pills-compact-icons', 'pills + compact con iconos', 'Tamaños', { variant: 'pills', size: 'compact', '[tabs]': 'iconTabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('overflow-icons', 'no caben · con iconos (flechas)', 'Contenido', { '[tabs]': 'manyIconTabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('overflow-counts', 'no caben · con contador (flechas)', 'Contenido', { '[tabs]': 'manyCountTabs', '[(active)]': 'active' }, { boxClass: 'w-72' }),
      named('fit-icons', 'caben · con iconos (a lo ancho)', 'Contenido', { '[tabs]': 'iconTabs', '[(active)]': 'active' }, { boxClass: 'w-[26rem] max-w-full' }),
      named('fit-counts', 'caben · con contador (a lo ancho)', 'Contenido', { '[tabs]': 'countTabs', '[(active)]': 'active' }, { boxClass: 'w-[26rem] max-w-full' }),
    ],
  },
  // uis:end
  // uis:begin(popover)
  {
    id: 'popover',
    label: 'Popover',
    selector: 'sa-popover',
    description: 'Un panel anclado a un botón, en cada posición, tamaño y estilo, que se cierra al hacer clic fuera.',
    affects: ['Radio de bordes', 'Tamaño de fuente'],
    bySection: true,
    // Las clases del consumidor y el nombre accesible del botón.
    notShown: ['triggerStyleClass', 'triggerActiveClass', 'triggerAriaLabel', 'optionStyleClass', 'triggerTooltipStyleClass', 'popoverStyleClass'],
    code: `<sa-popover triggerIcon="Ellipsis">Contenido del popover</sa-popover>`,
    variants: [
      ...(['top', 'bottom', 'left', 'right'] as const).map((position) => named(position, position, 'Posición', { position, triggerIcon: 'Ellipsis' }, { text: 'Contenido del popover' })),
      ...(['small', 'medium', 'high'] as const).map((size) => named(`size-${size}`, `triggerSize="${size}"`, 'Disparador', { triggerSize: size, triggerIcon: 'Ellipsis' }, { text: 'Contenido del popover' })),
      named('trigger-text', 'triggerVariant="text"', 'Disparador', { triggerIcon: 'Ellipsis', triggerVariant: 'text' }, { text: 'Contenido del popover' }),
      named('trigger-icon', 'triggerIcon e iconSize', 'Disparador', { triggerIcon: 'Settings', triggerIconSize: 20 }, { text: 'Contenido del popover' }),
      named('trigger-tooltip', 'triggerTooltip', 'Disparador', { triggerIcon: 'Ellipsis', triggerTooltip: 'Más opciones', triggerTooltipPosition: 'top', triggerTooltipDelay: 300 }, { text: 'Contenido del popover' }),
      named('offset', 'offsetX y offsetY', 'Panel', { triggerIcon: 'Ellipsis', offsetX: 16, offsetY: 8 }, { text: 'Contenido del popover' }),
      named('match-width', 'matchTriggerWidth', 'Panel', { triggerIcon: 'Ellipsis', matchTriggerWidth: true }, { text: 'Contenido del popover' }),
      named('actions', 'actions', 'Acciones', { actions: true, items: asRef('items', ACTIONS), triggerIcon: 'Ellipsis' }),
      named('actions-text', 'optionVariant="text"', 'Acciones', { actions: true, items: asRef('items', ACTIONS), optionVariant: 'text', triggerIcon: 'Ellipsis' }),
      named('actions-keep', 'closeOnSelect apagado', 'Acciones', { actions: true, items: asRef('items', ACTIONS), closeOnSelect: false, triggerIcon: 'Ellipsis' }),
    ],
  },
  // uis:end
  // uis:begin(search)
  {
    id: 'search',
    label: 'Buscador',
    selector: 'sa-search',
    description: 'Un campo de búsqueda que se puede colapsar a un botón, en tres modos.',
    affects: ['Tamaño de botones', 'Densidad', 'Tamaño de fuente'],
    bySection: true,
    // Las clases del campo interno.
    notShown: ['inputClass', 'widthRem', 'maxResults', 'debounceMs'],
    code: `<sa-search [control]="query" placeholder="Buscar..." (searchEnter)="search($event)" />`,
    variants: [
      ...(['input', 'chat', 'collapsed'] as const).map((mode) => named(`mode-${mode}`, `mode="${mode}"`, 'Modos', { mode, control: asRef('query', null) })),
      named('placeholder', 'placeholder', 'Texto', { placeholder: 'Buscar contactos…', control: asRef('query', null) }),
      named('results', 'source', 'Resultados', { source: asRef('searchProducts', searchProducts), resultsLabel: 'Productos', placeholder: 'Escribe «taza»…', control: asRef('query', null) }, { boxClass: 'w-80 max-w-full' }),
    ],
  },
  // uis:end
  // uis:begin(theme-color-picker)
  {
    id: 'theme-color-picker',
    label: 'Selector de colores del tema',
    selector: 'sa-theme-color-picker',
    description: 'Un botón que abre el panel para elegir el color primario y el de la superficie del tema.',
    affects: ['Tamaño de botones'],
    bySection: true,
    // Las clases del consumidor y las del tooltip.
    notShown: ['triggerClass', 'triggerTooltipStyleClass'],
    code: `<sa-theme-color-picker triggerTooltip="Colores del tema" />`,
    variants: [
      ...(['small', 'medium', 'high'] as const).map((size) => named(`size-${size}`, `size="${size}"`, 'Tamaños', { size })),
      ...(['top', 'bottom', 'left', 'right'] as const).map((position) => named(`panel-${position}`, `panelPosition="${position}"`, 'Posición del panel', { panelPosition: position })),
      ...(['top', 'bottom', 'left', 'right'] as const).map((position) => named(`tooltip-${position}`, `tooltip ${position}`, 'Tooltip', { triggerTooltip: 'Colores del tema', triggerTooltipPosition: position })),
    ],
  },
  // uis:end
  // uis:begin(table)
  {
    id: 'table',
    label: 'Tabla',
    selector: 'sa-table',
    description: 'Tabla de datos con paginación, carga diferida, esqueletos de carga, filas seleccionables y plantillas.',
    affects: ['Densidad'],
    bySection: true,
    boxMinHeight: 'min-h-80',
    previewClass: 'w-[40rem] max-w-full',
    // Las plantillas y las clases por fila son código de quien la usa; el total diferido va con `lazy`.
    notShown: ['cellTemplates', 'skeletonCellTemplates', 'rowExpansionTemplate', 'footerTemplate', 'rowClass', 'pageReset', 'lazyTotalRecords', 'expandable', 'expandTrigger', 'lazy', 'itemLabel'],
    code: `<sa-table [value]="users" [columns]="columns" dataKey="id" [rows]="10" />`,
    variants: [
      named('basic', 'datos', 'Datos', { ...TABLE_BASE }),
      named('empty', 'sin datos', 'Datos', { ...TABLE_BASE, value: asRef('[]', []), emptyMessage: 'Aún no hay usuarios.' }),
      named('loading', 'skeletonPendingRows', 'Carga', { ...TABLE_BASE, loading: true, skeletonPendingRows: asRef('pending', TABLE_PENDING) }),
      named('skeleton-rows', 'skeletonRows, sin pistas', 'Carga', { ...TABLE_BASE, loading: true, skeletonRows: 3 }),
      named('no-paginator', 'sin paginador', 'Paginación', { ...TABLE_BASE, paginator: false }),
      named('rows', 'rows 2', 'Paginación', { ...TABLE_BASE, rows: 2, rowsPerPageOptions: asRef('[2, 5]', [2, 5]) }),
      named('selectable', 'selectable', 'Selección', { ...TABLE_BASE, selectable: true }),
      named('clickable', 'clickableRows', 'Selección', { ...TABLE_BASE, clickableRows: true }),
    ],
  },
  // uis:end
  // uis:begin(datepicker)
  {
    id: 'datepicker',
    label: 'Selector de fecha',
    selector: 'sa-datepicker',
    description: 'Un campo de fecha con calendario, límites de rango y hora opcional.',
    affects: ['Radio de bordes', 'Tamaño de fuente'],
    bySection: true,
    previewClass: 'w-64',
    notShown: ['inputId', 'showErrorMessage', 'maxDate', 'showCurrentTime'],
    code: `<sa-datepicker label="Fecha" [formControl]="date" />`,
    variants: [
      ...MODES.map((mode) => named(`mode-${mode}`, `variant="${mode}"`, 'Modos', { label: 'Entrega', variant: mode })),
      named('placeholder', 'placeholder', 'Opciones', { label: 'Entrega', placeholder: 'Elige un día' }),
      named('required', 'required', 'Opciones', { label: 'Entrega', required: true }),
      named('min-date', 'minDate', 'Opciones', { label: 'Desde hoy', minDate: asRef('today', new Date()) }),
      named('manual-time', 'allowManualTime', 'Opciones', { label: 'Con hora', allowManualTime: true }),
    ],
  },
  // uis:end
  // uis:begin(section-nav)
  {
    id: 'section-nav',
    label: 'Navegación por secciones',
    selector: 'sa-section-nav',
    description: 'Una lista vertical de secciones para páginas de ajustes.',
    affects: [],
    bySection: true,
    boxMinHeight: 'min-h-64',
    previewClass: 'w-[40rem] max-w-full',
    code: `<sa-section-nav title="Reportes" [items]="sections" [(active)]="section" />`,
    variants: [
      named('basic', 'title', 'Navegación', { title: 'Reportes', items: asRef('sections', NAV_SECTIONS), active: 'profile' }),
      named('description', 'description', 'Navegación', { title: 'Reportes', description: 'Tu cuenta', items: asRef('sections', NAV_SECTIONS), active: 'profile' }),
      named('summary', 'summary', 'Resumen', { title: 'Reportes', items: asRef('sections', NAV_SECTIONS), active: 'security' }),
    ],
  },
  // uis:end
  // uis:begin(selectable-item)
  {
    id: 'selectable-item',
    label: 'Fila seleccionable',
    selector: 'sa-selectable-item',
    description: 'Una fila de una lista que se elige, con título, subtítulo y un color de acento.',
    affects: [],
    bySection: true,
    previewClass: 'w-72',
    code: `<sa-selectable-item title="Ana Pérez" [selected]="true" (itemClick)="open(ana)" />`,
    variants: [
      named('default', 'title', 'Estados', { title: 'Ana Pérez', subtitle: 'Hace 5 minutos' }),
      named('selected', 'selected', 'Estados', { title: 'Ana Pérez', subtitle: 'Hace 5 minutos', selected: true }),
      named('dimmed', 'dimmed', 'Estados', { title: 'Ana Pérez', subtitle: 'Hace 5 minutos', dimmed: true }),
      ...STATUSES.map((status) => named(`accent-${status.value}`, status.label.toLowerCase(), 'Acento', { title: status.label, subtitle: 'Ticket #1042', selected: true, accentColor: status.color })),
    ],
  },
  // uis:end
  // uis:begin(reorder-list)
  {
    id: 'reorder-list',
    label: 'Lista reordenable',
    selector: 'sa-reorder-list',
    description: 'Una lista cuyos elementos se reordenan arrastrándolos, desde cualquier parte de la fila o solo desde su asa de seis puntos, que también responde a las flechas.',
    affects: [],
    bySection: true,
    boxMinHeight: 'min-h-64',
    previewClass: 'w-64',
    notShown: ['itemTemplate', 'trackBy', 'items'],
    code: `<sa-reorder-list [items]="items" [itemTemplate]="row" [trackBy]="byId" (reordered)="items = $event" />`,
    variants: [
      named('basic', 'lista', 'Lista', { '[items]': 'items', '[itemTemplate]': 'row', '[trackBy]': 'byId', '(reordered)': 'items = $event' }),
      named('styled', 'styleClass', 'Lista', { '[items]': 'items', '[itemTemplate]': 'row', '[trackBy]': 'byId', styleClass: 'gap-1', '(reordered)': 'items = $event' }),
      named('handle', 'handle', 'Con asa', { '[items]': 'items', '[itemTemplate]': 'row', '[trackBy]': 'byId', handle: true, '(reordered)': 'items = $event' }),
    ],
  },
  // uis:end
  // uis:begin(preview)
  {
    id: 'preview',
    label: 'Vista previa de imagen',
    selector: 'sa-preview',
    description: 'Subida de una imagen con su vista previa y la acción de quitarla.',
    affects: [],
    bySection: true,
    previewClass: 'w-72',
    code: `<sa-preview label="logotipo" [imageUrl]="url" (fileSelected)="upload($event)" (removed)="url = null" />`,
    variants: [
      named('empty', 'sin imagen', 'Estados', { label: 'logotipo' }),
      named('image', 'imageUrl', 'Estados', { label: 'logotipo', imageUrl: asRef('url', AVATAR_IMAGE) }),
      named('disabled', 'disabled', 'Estados', { label: 'logotipo', disabled: true }),
      named('hint', 'hint', 'Textos', { label: 'portada', hint: 'PNG o JPG, hasta 2 MB' }),
      named('icon', 'placeholderIcon', 'Textos', { label: 'foto', placeholderIcon: 'Camera' }),
    ],
  },
  // uis:end
  // uis:begin(image-upload)
  {
    id: 'image-upload',
    label: 'Subir imagen',
    selector: 'sa-image-upload',
    description: 'Un cuadro que es la miniatura de una imagen y el botón para subirla o cambiarla, para formularios y listas.',
    affects: [],
    bySection: true,
    notShown: ['accept'],
    code: `<sa-image-upload label="logo" [imageUrl]="url" [loading]="uploading()" (fileSelected)="upload($event)" />`,
    variants: [
      named('empty', 'sin imagen', 'Estados', { label: 'logo' }),
      named('image', 'imageUrl', 'Estados', { label: 'logo', imageUrl: asRef('url', AVATAR_IMAGE) }),
      named('loading', 'loading', 'Estados', { label: 'logo', loading: true }),
      named('disabled', 'disabled', 'Estados', { label: 'logo', disabled: true }),
      ...(['small', 'medium', 'large'] as const).map((size) => named(`size-${size}`, size, 'Tamaños', { label: 'foto', size, imageUrl: asRef('url', AVATAR_IMAGE) })),
    ],
  },
  // uis:end
  // uis:begin(media-preview)
  {
    id: 'media-preview',
    label: 'Visor de medios',
    selector: 'sa-media-preview',
    description: 'Un visor de imágenes y documentos dentro de un modal.',
    affects: [],
    bySection: true,
    code: `<sa-media-preview [(visible)]="open" kind="image" [url]="url" />`,
    variants: [
      named('image', 'kind="image"', 'Tipos', { '[(visible)]': 'open', kind: 'image', url: asRef('url', SAMPLE_PHOTO) }),
      named('file-name', 'fileName', 'Tipos', { '[(visible)]': 'open', kind: 'image', url: asRef('url', SAMPLE_PHOTO), fileName: 'portada.svg' }),
    ],
  },
  // uis:end
  // uis:begin(weekly-schedule)
  {
    id: 'weekly-schedule',
    label: 'Horario semanal',
    selector: 'sa-weekly-schedule',
    description: 'El editor de las horas de atención de cada día de la semana.',
    affects: [],
    bySection: true,
    boxMinHeight: 'min-h-96',
    previewClass: 'w-[30rem] max-w-full',
    code: `<sa-weekly-schedule label="Horario de atención" [(value)]="schedule" />`,
    variants: [
      named('empty', 'vacío', 'Horario', { label: 'Horario de atención', value: '' }),
      named('workweek', 'lunes a viernes', 'Horario', { label: 'Horario de atención', value: 'Lun-Vie 8:00-17:00 · Sáb 9:00-13:00' }),
      named('all-day', '24 horas', 'Horario', { label: 'Soporte', value: 'Todos los días 24 horas' }),
    ],
  },
  // uis:end
  // uis:begin(carousel)
  {
    id: 'carousel',
    label: 'Carrusel',
    selector: 'sa-carousel',
    description: 'Imágenes o tarjetas que pasan solas con su barra de progreso, se arrastran y se abren en pantalla completa; con fullscreenCover, el visor toma la forma de cada foto.',
    affects: [],
    bySection: true,
    boxMinHeight: 'min-h-80',
    previewClass: 'w-[28rem] max-w-full',
    notShown: ['itemsKey', 'itemsStateKey', 'activeItemKey', 'active'],
    code: `<sa-carousel [images]="images" />`,
    variants: [
      named('autoplay', 'autoPlay', 'Imágenes', { images: asRef('images', CAROUSEL_IMAGES) }),
      named('duration', 'autoPlayDuration', 'Imágenes', { images: asRef('images', CAROUSEL_IMAGES), autoPlayDuration: 2000 }),
      named('manual', 'sin autoPlay', 'Imágenes', { images: asRef('images', CAROUSEL_IMAGES), autoPlay: false }),
      named('single', 'una imagen', 'Imágenes', { images: asRef('images', CAROUSEL_IMAGES.slice(0, 1)) }),
      named('viewer', 'fullscreenCover', 'Visor', { images: asRef('images', CAROUSEL_SHAPES), autoPlay: false, fullscreenCover: true }),
      named('narrow', 'narrowImages', 'En el teléfono', { images: asRef('images', CAROUSEL_IMAGES), narrowImages: asRef('narrowImages', CAROUSEL_NARROW), autoPlay: false }),
      named('framing', 'framingEnabled', 'Encuadre', { images: asRef('images', CAROUSEL_SHAPES), autoPlay: false, framingEnabled: true, imageFocusX: asRef('focusX', [50, 50, 50]), imageFocusY: asRef('focusY', [50, 20, 80]) }),
      named('cards', 'mode="card"', 'Tarjetas', { mode: 'card', autoPlay: false }, {
        code: `<sa-carousel mode="card" [autoPlay]="false">
  @for (product of products; track product.id) {
    <article saCarouselItem [attr.data-carousel-key]="product.id">
      <h3 data-carousel-title>{{ product.name }}</h3>
    </article>
  }
</sa-carousel>`,
      }),
    ],
  },
  // uis:end
  // uis:begin(timeline)
  {
    id: 'timeline',
    label: 'Línea de tiempo',
    selector: 'sa-timeline',
    description: 'Hitos en orden sobre una línea, en una columna o alternados a los dos lados; en un contenedor estrecho, la alternada vuelve a la columna.',
    affects: [],
    bySection: true,
    boxMinHeight: 'min-h-80',
    previewClass: 'w-[36rem] max-w-full',
    notShown: ['ariaLabel'],
    code: `<sa-timeline [items]="items" />`,
    variants: [
      named('stacked', 'stacked', 'En columna', { items: asRef('items', TIMELINE_ITEMS) }),
      named('stacked-image', 'con imagen', 'En columna', { items: asRef('items', TIMELINE_ITEMS.slice(0, 2).map((item, index) => ({ ...item, imageUrl: sampleImage(40 + index * 160, item.label) }))) }),
      named('alternating', 'alternating', 'Alternada', { items: asRef('items', TIMELINE_ITEMS), layout: 'alternating' }),
    ],
  },
  // uis:end
  // uis:begin(site-header)
  {
    id: 'site-header',
    label: 'Header de sitio',
    selector: 'sa-site-header',
    description: 'El header de una tienda o una página pública: al bajar se convierte en una pastilla a lo ancho, o se queda fijo arriba con el fondo translúcido. En un contenedor estrecho, los enlaces pasan a un menú.',
    affects: [],
    bySection: true,
    boxMinHeight: 'min-h-80',
    previewClass: 'w-[56rem] max-w-full',
    notShown: ['logoUrl', 'homeHref', 'ariaLabel'],
    code: `<sa-site-header brand="Tu tienda" [links]="links" [actions]="actions" (navigate)="go($event)" (actionClick)="open($event)" />`,
    variants: [
      named('pill', 'pill', 'Pastilla', { brand: 'Tu tienda', links: asRef('links', SITE_LINKS), actions: asRef('actions', SITE_ACTIONS), mode: 'pill' }),
      named('fixed', 'fixed', 'Fijo', { brand: 'Tu tienda', links: asRef('links', SITE_LINKS), actions: asRef('actions', SITE_ACTIONS), mode: 'fixed' }),
      named('narrow', 'en móvil', 'Móvil', { brand: 'Tu tienda', links: asRef('links', SITE_LINKS), actions: asRef('actions', SITE_ACTIONS), mode: 'pill' }, { boxClass: 'w-[22rem] max-w-full' }),
      named('mobile-menu', 'mobileMenuActionIds', 'Móvil', { brand: 'Tu tienda', links: asRef('links', SITE_LINKS), actions: asRef('actions', SITE_ACTIONS), mode: 'pill', mobileMenuActionIds: asRef("['account']", ['account']) }, { boxClass: 'w-[22rem] max-w-full' }),
      named('actions-menu', 'actionsInMenu', 'Móvil', { brand: 'Tu tienda', links: asRef('links', SITE_LINKS), actions: asRef('actions', SITE_ACTIONS), mode: 'pill', actionsInMenu: true }, { boxClass: 'w-[22rem] max-w-full' }),
    ],
  },
  // uis:end
  // uis:begin(page-hero)
  {
    id: 'page-hero',
    label: 'Cabecera de página',
    selector: 'sa-page-hero',
    description: 'La cabecera de una pantalla del panel: de qué sección es, su título, su descripción y, a la derecha, su acción.',
    affects: [],
    bySection: true,
    previewClass: 'w-[40rem] max-w-full',
    code: `<sa-page-hero eyebrow="Administración" heading="Órdenes" description="Revisa y aprueba los pedidos.">\n  <sa-button hero-actions label="Nueva" icon="Plus" />\n</sa-page-hero>`,
    variants: [
      named('basic', 'con descripción', 'Cabecera', { eyebrow: 'Administración', heading: 'Órdenes', description: 'Revisa y aprueba los pedidos.' }),
      named('short', 'solo título', 'Cabecera', { eyebrow: 'General', heading: 'Métricas' }),
    ],
  },
  // uis:end
  // uis:begin(kpi-grid)
  {
    id: 'kpi-grid',
    label: 'Indicadores',
    selector: 'sa-kpi-grid',
    description: 'Una tarjeta por cifra con su icono, su nombre y su detalle; mientras carga, las cifras son barras.',
    affects: [],
    bySection: true,
    previewClass: 'w-[48rem] max-w-full',
    code: `<sa-kpi-grid [items]="kpis" [loading]="loading()" />`,
    variants: [
      named('figures', 'cifras', 'Estado', { items: asRef('kpis', KPIS) }),
      named('loading', 'cargando', 'Estado', { items: asRef('kpis', KPIS), loading: true }),
    ],
  },
  // uis:end
  // uis:begin(chip)
  {
    id: 'chip',
    label: 'Chip',
    selector: 'sa-chip',
    description: 'Un dato corto en una píldora de su color, con un icono si lo lleva: un estado, una etiqueta.',
    affects: [],
    bySection: true,
    code: `<sa-chip icon="CircleCheck" color="var(--app-status-online)">Activo</sa-chip>`,
    variants: [
      named('active', 'activo', 'Estados', { color: 'var(--app-status-online)', icon: 'CircleCheck' }, { text: 'Activo' }),
      named('inactive', 'inactivo', 'Estados', { color: 'var(--app-status-away)', icon: 'Clock' }, { text: 'Inactivo' }),
      named('blocked', 'bloqueado', 'Estados', { color: 'var(--app-status-busy)', icon: 'Lock' }, { text: 'Bloqueado' }),
      named('plain', 'sin icono', 'Estados', { color: 'var(--app-text-subtle)' }, { text: 'Apagado' }),
    ],
  },
  // uis:end
  // uis:begin(donut)
  {
    id: 'donut',
    label: 'Gráfico de dona',
    selector: 'sa-donut',
    description: 'El reparto de un total en segmentos de color; al cambiar los valores, el anillo crece hasta el nuevo reparto.',
    affects: [],
    bySection: true,
    code: `<sa-donut [segments]="segments" />`,
    variants: [
      named('segments', 'tres segmentos', 'Reparto', { segments: asRef('segments', SEGMENTS) }, { boxClass: 'w-40' }),
      named('half', 'dos segmentos', 'Reparto', { segments: asRef('half', SEGMENTS.slice(0, 2)) }, { boxClass: 'w-40' }),
    ],
  },
  // uis:end
  // uis:begin(paginator)
  {
    id: 'paginator',
    label: 'Paginador',
    selector: 'sa-paginator',
    description: 'Las páginas de una lista con anterior y siguiente, el tramo que se ve y, si se piden, las filas por página.',
    affects: [],
    bySection: true,
    previewClass: 'w-[40rem] max-w-full',
    notShown: ['end'],
    code: `<sa-paginator [page]="page()" [pageSize]="20" [total]="total()" (pageSelect)="page.set($event)" />`,
    variants: [
      named('basic', 'páginas', 'Paginador', { page: 0, pageSize: 20, total: 134 }),
      named('label', 'con nombre', 'Paginador', { page: 2, pageSize: 20, total: 134, itemLabel: 'pedidos' }),
      named('sizes', 'filas por página', 'Paginador', { page: 0, pageSize: 20, total: 134, pageSizeOptions: asRef('sizes', [10, 20, 50]) }),
    ],
  },
  // uis:end
  // uis:begin(skeleton-region)
  {
    id: 'skeleton-region',
    label: 'Esqueleto',
    selector: '[saSkeletonRegion]',
    tag: 'div',
    description: 'La vista real hace de esqueleto mientras carga: cada dato marcado con data-sk-dynamic es una barra del largo de su texto y, al llegar, las barras se retiran de arriba hacia abajo.',
    affects: [],
    bySection: true,
    boxMinHeight: 'min-h-64',
    code: `<div [saSkeletonRegion]="loading()">\n  <p data-sk-dynamic>{{ customer.name }}</p>\n  <p data-sk-dynamic>{{ customer.email }}</p>\n</div>`,
    variants: [
      named('reveal', 'de cargando a listo', 'Al llegar los datos', { saSkeletonRegion: true }, {
        boxClass: 'w-80 max-w-full',
        code: `<div [saSkeletonRegion]="loading()">
  <span data-sk-dynamic data-sk-box><sa-avatar [label]="initials" /></span>
  <p data-sk-dynamic>{{ customer.name }}</p>
  <p data-sk-dynamic>{{ customer.email }}</p>
</div>`,
      }),
      named('text', 'un dato', 'Textos', { saSkeletonRegion: true }, { boxClass: 'w-56', code: `<p data-sk-dynamic>{{ customer.name }}</p>` }),
      named('lines', 'data-sk-lines', 'Textos', { saSkeletonRegion: true }, { boxClass: 'w-72 max-w-full', code: `<p data-sk-dynamic data-sk-lines>{{ message.body }}</p>` }),
      named('box', 'data-sk-box', 'Formas', { saSkeletonRegion: true }, { boxClass: 'w-32', code: `<span data-sk-dynamic data-sk-box><img [src]="photo" alt="" /></span>` }),
      named('round', 'data-sk-round', 'Formas', { saSkeletonRegion: true }, { boxClass: 'w-16', code: `<span data-sk-dynamic data-sk-round><sa-avatar [label]="initials" /></span>` }),
      named('pill', 'data-sk-box="pill"', 'Formas', { saSkeletonRegion: true }, { boxClass: 'w-32', code: `<span data-sk-dynamic data-sk-box="pill">{{ status }}</span>` }),
      named('rows', 'filas con las pistas del API', 'Filas', { saSkeletonRegion: true }, {
        boxClass: 'w-96 max-w-full',
        code: `<ul [saSkeletonRegion]="loading()">
  <!-- skeleton.pending('customers', 'rows', { name: 'Nombre', email: 'correo' }, 3) -->
  @for (row of rows(); track row.id) {
    <li data-sk-row>
      <strong data-sk-dynamic>{{ row.name }}</strong>
      <span data-sk-dynamic>{{ row.email }}</span>
    </li>
  }
</ul>`,
      }),
    ],
  },
  // uis:end
  // uis:begin(thread-find)
  {
    id: 'thread-find',
    label: 'Buscar en la conversación',
    selector: 'sa-thread-find',
    description: 'Busca dentro de un hilo: marca las coincidencias y las recorre con las flechas o con Enter.',
    affects: [],
    bySection: true,
    previewClass: 'w-[28rem] max-w-full',
    notShown: ['within'],
    code: `<sa-thread-find [messages]="messages" [within]="thread" (found)="go($event)" (closed)="finding.set(false)" />`,
    variants: [
      // Aquí solo se muestran: si pidieran el foco, la página bajaría hasta ellos.
      named('basic', 'buscador', 'Buscar', { messages: asRef('messages', THREAD), focusOnOpen: false }),
      named('short', 'un mensaje', 'Buscar', { messages: asRef('message', THREAD.slice(0, 1)), focusOnOpen: false }),
    ],
  },
  // uis:end
  // uis:begin(conversation-card)
  {
    id: 'conversation-card',
    label: 'Tarjeta de conversación',
    selector: 'sa-conversation-card',
    description: 'Una fila de la lista de conversaciones: el contacto, el canal, la vista previa, la hora, el estado y lo que no se ha leído.',
    affects: [],
    bySection: true,
    previewClass: 'w-[24rem] max-w-full',
    notShown: ['photo', 'tone', 'waiting'],
    code: `<sa-conversation-card name="Ana López" preview="¿Tienen envío?" [unread]="2" [at]="lastAt" (choose)="open(chat)" />`,
    variants: [
      named('unread', 'sin leer', 'Chat', { name: 'Ana López', preview: '¿Tienen envío a domicilio?', unread: 2, at: '2026-12-24T10:00:00Z', meta: 'Chat web', status: 'Abierta' }),
      named('active', 'abierta', 'Chat', { name: 'Carlos Méndez', preview: 'Gracias, ya envié el comprobante.', prefix: 'Tú', active: true, at: '2026-12-24T09:00:00Z', meta: 'Chat web', status: 'En espera' }),
      named('mail', 'correo', 'Correo', { name: 'Lucía Herrera', preview: 'Factura de mi pedido', channel: 'mail', at: '2026-12-23T18:00:00Z', meta: 'Factura de mi pedido' }),
      named('loading', 'cargando', 'Estado', { name: 'Nombre y apellido', preview: 'El último mensaje', loading: true }),
    ],
  },
  // uis:end
];

/** Las variantes de una tarjeta, juntas por grupo y en el orden en que aparecen. */
export function groupsOf(entry: UiComponentEntry): readonly { readonly name: string; readonly variants: readonly UiVariant[] }[] {
  const groups = new Map<string, UiVariant[]>();
  for (const item of entry.variants) groups.set(item.group, [...(groups.get(item.group) ?? []), item]);
  return Array.from(groups, ([name, variants]) => ({ name, variants }));
}

/** El código de una variante: el escrito a mano o la etiqueta que sale de sus propiedades. */
export function codeOfVariant(entry: UiComponentEntry, item: UiVariant, extra: UiProps = {}, zones: ReadonlySet<string> = new Set()): string {
  const props = { ...entry.baseProps, ...item.props, ...extra };
  if (item.code) return typeof item.code === 'function' ? item.code(props) : item.code;
  const content = entry.content ? entry.content(zones) : (item.text ?? '');
  return snippet(entry.tag ?? entry.selector, props, content);
}

export { ACTIONS };
