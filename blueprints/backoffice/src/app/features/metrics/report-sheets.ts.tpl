import { ORDER_STATUS } from '@shared/orders/orders.service';
import type { SalesReport } from '@features/metrics/services/reports.service';
import { formatPrice } from '@shared/utils/format-price';

/** Una celda: texto, número o dinero en la moneda del negocio. */
export type Cell = string | number | { readonly money: number };

export type ReportSheetId = 'summary' | 'days' | 'products' | 'statuses' | 'inventory';

interface ReportColumn {
  readonly label: string;
  readonly width: number;
  readonly numeric?: boolean;
}

/** Cómo se alinea una columna, encabezado y celdas, igual en la pantalla, el PDF y el Excel: la primera nombra cada fila. */
export const columnAlign = (index: number): 'left' | 'center' => (index ? 'center' : 'left');

export interface ReportSheet {
  readonly id: ReportSheetId;
  readonly title: string;
  readonly columns: readonly ReportColumn[];
  readonly rows: readonly (readonly Cell[])[];
}

export const cellText = (cell: Cell): string => (typeof cell === 'object' ? formatPrice(cell.money) : String(cell));

/** `AAAA-MM-DD` como se lee en español. */
export const shortDate = (date: string): string => date.split('-').reverse().join('/');

export const LOW_STOCK = 3;
export type StockState = 'Agotado' | 'Pocas' | 'Con stock';
export const stockState = (stock: number): StockState => (stock === 0 ? 'Agotado' : stock <= LOW_STOCK ? 'Pocas' : 'Con stock');

/** Los totales del inventario, contados variante por variante. */
export function inventorySummary(rows: NonNullable<SalesReport['inventory']>) {
  const count = (state: StockState) => rows.filter((row) => stockState(row.stock) === state).length;
  return {
    units: rows.reduce((total, row) => total + row.stock, 0),
    value: rows.reduce((total, row) => total + row.stock * row.price, 0),
    inStock: count('Con stock'),
    low: count('Pocas'),
    out: count('Agotado'),
  };
}

/** El reporte como tablas: la misma fuente para la vista previa, el Excel y el PDF. */
export function reportSheets({ sales, days, products, statuses, inventory }: SalesReport): readonly ReportSheet[] {
  const money = (value: number): Cell => ({ money: value });
  const number = (label: string, width: number) => ({ label, width, numeric: true });
  const orders = number('Pedidos', 10);
  const stock = inventory && inventorySummary(inventory);
  const sheets: ReportSheet[] = [
    {
      id: 'summary',
      title: 'Resumen',
      columns: [{ label: 'Concepto', width: 34 }, number('Valor', 18)],
      rows: [
        ['Total vendido', money(sales.total)],
        ['Pedidos aprobados', sales.orders],
        ['Unidades vendidas', sales.units],
        ['Promedio por pedido', money(sales.average)],
        ...(stock
          ? ([
              ['Unidades en inventario', stock.units],
              ['Valor del inventario a precio de venta', money(stock.value)],
              ['Variantes con stock', stock.inStock],
              ['Variantes con pocas unidades', stock.low],
              ['Variantes agotadas', stock.out],
            ] satisfies Cell[][])
          : []),
      ],
    },
    {
      id: 'days',
      title: 'Ventas por día',
      columns: [{ label: 'Fecha', width: 14 }, orders, number('Total', 16)],
      rows: days.map((day) => [shortDate(day.date), day.orders, money(day.total)]),
    },
    {
      id: 'products',
      title: 'Productos vendidos',
      columns: [{ label: 'Producto', width: 34 }, { label: 'Variante', width: 10 }, number('Unidades', 10), number('Total', 16)],
      rows: products.map((product) => [product.name, product.size, product.units, money(product.total)]),
    },
    {
      id: 'statuses',
      title: 'Pedidos por estado',
      columns: [{ label: 'Estado', width: 16 }, orders, number('Monto', 16)],
      rows: statuses.map((row) => [ORDER_STATUS[row.status], row.orders, money(row.total)]),
    },
  ];
  if (inventory) {
    sheets.push({
      id: 'inventory',
      title: 'Inventario',
      columns: [{ label: 'Producto', width: 34 }, { label: 'Variante', width: 10 }, number('Stock', 8), number('Precio', 14), number('Valor', 16), { label: 'Situación', width: 12 }, { label: 'En tienda', width: 10 }],
      rows: inventory.map((row) => [row.name, row.size, row.stock, money(row.price), money(row.stock * row.price), stockState(row.stock), row.published ? 'Sí' : 'No']),
    });
  }
  return sheets;
}
