import type { SalesReport } from '@features/metrics/services/reports.service';

/** Un reporte pequeño con un caso de cada cosa. */
export const sampleReport = (): SalesReport => ({
  sales: { total: 550, orders: 2, units: 4, average: 275 },
  days: [{ date: '2026-03-01', total: 450, orders: 1 }, { date: '2026-03-02', total: 0, orders: 0 }, { date: '2026-03-03', total: 100, orders: 1 }],
  products: [{ name: 'Blusa', size: 'M', units: 3, total: 300 }, { name: 'Falda', size: 'M', units: 1, total: 250 }],
  statuses: [{ status: 'approved', orders: 2, total: 550 }, { status: 'review', orders: 1, total: 250 }],
  breakdown: {
    brand: [{ name: 'Norte', units: 3, total: 300, stock: 3 }, { name: 'Alba', units: 0, total: 0, stock: 10 }],
    category: [{ name: 'Mujer', units: 3, total: 300, stock: 13 }],
    type: [{ name: 'Blusa', units: 3, total: 300, stock: 13 }],
  },
  inventory: [
    { name: 'Blusa', size: 'S', stock: 0, price: 100, published: true },
    { name: 'Blusa', size: 'M', stock: 3, price: 100, published: true },
    { name: 'Falda', size: 'M', stock: 10, price: 250, published: false },
  ],
});
