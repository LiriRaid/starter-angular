import { Injectable, inject } from '@angular/core';

import { sampleDelay } from '@shared/data/sample-delay';
import { ProductsService } from '@shared/products/products.service';
import { ReportsService, type BreakdownRow, type SalesReport } from './reports.service';

/** Un número que siempre es el mismo para la misma fecha: el reporte de ejemplo no cambia al volver a pedirlo. */
const seeded = (text: string): number => [...text].reduce((sum, char) => (sum * 31 + char.charCodeAt(0)) % 9973, 7) / 9973;

const dates = (from: string, to: string): string[] => {
  const days: string[] = [];
  for (let day = new Date(`${from}T00:00:00`); day <= new Date(`${to}T00:00:00`) && days.length < 400; day.setDate(day.getDate() + 1)) {
    days.push(`${day.getFullYear()}-${String(day.getMonth() + 1).padStart(2, '0')}-${String(day.getDate()).padStart(2, '0')}`);
  }
  return days;
};

/**
 * Un reporte de ejemplo armado con el catálogo de ejemplo: ventas por día, por producto, por estado y el inventario de
 * hoy. Reemplázalo por `HttpReportsService` cuando tengas tu API.
 */
@Injectable()
export class InMemoryReportsService extends ReportsService {
  private readonly catalog = inject(ProductsService);

  override async sales(from: string, to: string): Promise<SalesReport> {
    await sampleDelay(500);
    if (!this.catalog.loaded()) await this.catalog.load().catch(() => undefined);
    const products = this.catalog.products();
    const days = dates(from, to).map((date) => {
      const orders = Math.round(seeded(date) * 9);
      return { date, orders, total: Math.round(orders * (35 + seeded(`${date}t`) * 40)) };
    });
    const orders = days.reduce((sum, day) => sum + day.orders, 0);
    const total = days.reduce((sum, day) => sum + day.total, 0);
    const sold = products.map((product, index) => ({ product, units: Math.round((orders * (products.length - index)) / (products.length * 3)) }));
    const group = (key: 'brand' | 'category' | 'type'): BreakdownRow[] => {
      const rows = new Map<string, BreakdownRow>();
      for (const { product, units } of sold) {
        const name = product[key] ?? 'Sin asignar';
        const row = rows.get(name) ?? { name, units: 0, total: 0, stock: 0 };
        rows.set(name, { name, units: row.units + units, total: row.total + units * product.price, stock: row.stock + product.sizes.reduce((sum, size) => sum + size.stock, 0) });
      }
      return [...rows.values()].sort((a, b) => b.total - a.total);
    };
    const units = sold.reduce((sum, entry) => sum + entry.units, 0);
    return {
      breakdown: { brand: group('brand'), category: group('category'), type: group('type') },
      sales: { total, orders, units, average: orders ? Math.round(total / orders) : 0 },
      days,
      products: sold.filter((entry) => entry.units > 0).map(({ product, units }) => ({ name: product.name, size: product.sizes[0]?.size ?? '', units, total: units * product.price })),
      statuses: [
        { status: 'approved', orders, total },
        { status: 'review', orders: Math.ceil(orders / 8), total: Math.round(total / 8) },
        { status: 'pending', orders: Math.ceil(orders / 10), total: Math.round(total / 10) },
        { status: 'cancelled', orders: Math.floor(orders / 15), total: Math.round(total / 15) },
      ],
      inventory: products.flatMap((product) => product.sizes.map((size) => ({ name: product.name, size: size.size, stock: size.stock, price: product.price, published: product.published }))),
    };
  }
}
