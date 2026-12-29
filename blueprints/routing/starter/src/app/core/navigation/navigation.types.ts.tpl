/** Una entrada del árbol de navegación. El mismo árbol alimenta los títulos, las migas y la barra lateral. */
export interface NavigationItem {
  readonly id: string;
  readonly title: string;
  /** Ruta absoluta del elemento. Los que solo agrupan a otros pueden omitirla. */
  readonly link?: string;
  /** Nombre del icono; el componente del icono decide qué significan los nombres. */
  readonly icon?: string;
  /** Los elementos `collapsable` abren sus hijos en lugar de navegar, así que las migas no los enlazan. */
  readonly type?: 'basic' | 'collapsable';
  /** Se usa como `<meta name="description">` de la página. */
  readonly description?: string;
  /** Los elementos ocultos de la barra lateral igual tienen título de página y migas. */
  readonly hidden?: (item: NavigationItem) => boolean;
  readonly children?: readonly NavigationItem[];
  /** Si la barra lateral muestra los hijos abiertos. La barra la actualiza al abrir y cerrar carpetas. */
  unfolded?: boolean;
}

export interface NavigationGroup {
  readonly label: string;
  readonly items: readonly NavigationItem[];
}
