export interface BreadcrumbItem {
  readonly label: string;
  /** Ausente en la última miga y en las entradas a las que no se puede navegar. */
  readonly link?: string;
  readonly icon?: string;
  readonly isLast: boolean;
}
