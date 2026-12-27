export interface BreadcrumbItem {
  readonly label: string;
  /** Absent for the last crumb and for entries that cannot be navigated to. */
  readonly link?: string;
  readonly icon?: string;
  readonly isLast: boolean;
}
