import type { OrderStatus } from '@shared/orders/orders.service';

/** Ventas aprobadas del periodo, pedidos creados en él y el inventario de hoy, por marca, categoría o tipo. */
export interface BreakdownRow {
  readonly name: string;
  readonly units: number;
  readonly total: number;
  readonly stock: number;
}

/** Ventas del periodo y existencias de hoy, repartidas por marca, categoría y tipo. */
export type ReportBreakdownData = Readonly<Record<'brand' | 'category' | 'type', readonly BreakdownRow[]>>;

export interface SalesReport {
  readonly breakdown: ReportBreakdownData;
  readonly sales: { readonly total: number; readonly orders: number; readonly units: number; readonly average: number };
  readonly days: readonly { readonly date: string; readonly total: number; readonly orders: number }[];
  readonly products: readonly { readonly name: string; readonly size: string; readonly units: number; readonly total: number }[];
  readonly statuses: readonly { readonly status: OrderStatus; readonly orders: number; readonly total: number }[];
  /** `null` para quien no puede ver el inventario. */
  readonly inventory: readonly { readonly name: string; readonly size: string; readonly stock: number; readonly price: number; readonly published: boolean }[] | null;
}

/**
 * Los reportes de Métricas. Las fechas van como `AAAA-MM-DD` en el calendario del negocio. Por defecto,
 * `InMemoryReportsService` (en `provideSampleData()`); para tu backend,
 * `{ provide: ReportsService, useClass: HttpReportsService }` en `app.config.ts`.
 */
export abstract class ReportsService {
  abstract sales(from: string, to: string): Promise<SalesReport>;
}
