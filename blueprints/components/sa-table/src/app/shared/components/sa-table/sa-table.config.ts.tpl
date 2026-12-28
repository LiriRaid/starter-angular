export type SaTableAlign = 'left' | 'center' | 'right';

export interface SaTableColumn {
  field: string;
  header: string;
  width?: string;
  align?: SaTableAlign;
  headerClass?: string;
  cellClass?: string;
}

export interface SaTablePageEvent {
  page: number;
  perPage: number;
}

export { buildPageItems } from '../sa-paginator/page-items';

export function alignClass(align: SaTableAlign | undefined): string {
  if (align === 'center') return 'text-center';
  if (align === 'right') return 'text-right';
  return 'text-left';
}

/** La columna de botones va centrada, encabezado y contenido. */
const columnSide = (column: SaTableColumn): SaTableAlign | undefined => column.align ?? (column.field === 'actions' ? 'center' : undefined);

export function headerClass(column: SaTableColumn): string {
  return [
    'whitespace-nowrap px-4 py-3 text-caption-1-bold uppercase tracking-wider text-(--app-text-subtle)',
    alignClass(columnSide(column)),
    column.headerClass ?? '',
  ].join(' ');
}

export function cellClass(column: SaTableColumn): string {
  return [
    'px-4 py-3 text-caption-1-regular text-(--app-text-color)',
    alignClass(columnSide(column)),
    column.cellClass ?? '',
  ].join(' ');
}
