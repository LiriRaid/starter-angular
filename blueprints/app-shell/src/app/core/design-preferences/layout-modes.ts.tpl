export type LayoutModeId =
  | 'wide-joined'
  | 'compact-joined'
  | 'floating-wide'
  | 'floating-compact'
  | 'transparent-joined'
  | 'transparent-floating';

/** Lo que un modo cambia en la estructura. Las hojas de estilo lo leen como `html[data-layout-traits~='floating']`. */
export interface LayoutTraits {
  /** La barra lateral muestra el icono sobre el texto, y la cabecera muestra un buscador en lugar de las migas. */
  readonly compact: boolean;
  /** La barra lateral, la cabecera y el contenido flotan sobre el fondo con un espacio entre ellos. */
  readonly floating: boolean;
  /** La barra lateral no tiene fondo propio. */
  readonly transparent: boolean;
}

export interface LayoutMode extends LayoutTraits {
  readonly id: LayoutModeId;
  readonly label: string;
  readonly description: string;
  /** Los modos que todavía no están construidos se muestran «En construcción» y no se pueden elegir. */
  readonly built: boolean;
}

/** Todas las disposiciones de la estructura. Cada una combina los tres rasgos: un solo juego de componentes, sin archivos por modo. */
export const LAYOUT_MODES: readonly LayoutMode[] = [
  {
    id: 'wide-joined',
    label: 'Sidebar ancho (unido)',
    description: 'Icono + texto en fila',
    built: false,
    compact: false,
    floating: false,
    transparent: false,
  },
  {
    id: 'compact-joined',
    label: 'Sidebar compacto (unido)',
    description: 'Icono encima del texto',
    built: true,
    compact: true,
    floating: false,
    transparent: false,
  },
  {
    id: 'floating-wide',
    label: 'Flotante (ancho)',
    description: 'Sidebar, header y contenido flotantes',
    built: true,
    compact: false,
    floating: true,
    transparent: false,
  },
  {
    id: 'floating-compact',
    label: 'Flotante (compacto)',
    description: 'Compacto + paneles flotantes',
    built: false,
    compact: true,
    floating: true,
    transparent: false,
  },
  {
    id: 'transparent-joined',
    label: 'Transparente (unido)',
    description: 'Sin fondo en el sidebar',
    built: false,
    compact: false,
    floating: false,
    transparent: true,
  },
  {
    id: 'transparent-floating',
    label: 'Transparente (flotante)',
    description: 'Sin fondo y paneles flotantes',
    built: false,
    compact: false,
    floating: true,
    transparent: true,
  },
];

/** Las disposiciones que la página de preferencias deja elegir al administrador. Edítala para ofrecer más o menos; `sa add layout` la amplía. */
export const ENABLED_LAYOUT_MODES: readonly LayoutModeId[] = ['compact-joined', 'floating-wide'];

/** La disposición que se muestra cuando nadie ha guardado otra. Tiene que estar en `ENABLED_LAYOUT_MODES`. */
export const DEFAULT_LAYOUT_MODE: LayoutModeId = 'floating-wide';

export const isEnabledLayoutMode = (value: unknown): value is LayoutModeId =>
  typeof value === 'string' && (ENABLED_LAYOUT_MODES as readonly string[]).includes(value);

export const layoutTraits = (id: LayoutModeId): LayoutTraits => {
  const mode =
    LAYOUT_MODES.find((candidate) => candidate.id === id) ??
    LAYOUT_MODES.find((candidate) => candidate.id === DEFAULT_LAYOUT_MODE);
  return {
    compact: mode?.compact ?? false,
    floating: mode?.floating ?? false,
    transparent: mode?.transparent ?? false,
  };
};
