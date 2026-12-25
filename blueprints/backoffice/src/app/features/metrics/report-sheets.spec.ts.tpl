import { cellText, columnAlign, reportSheets } from './report-sheets';
import { CURRENCY_SYMBOL } from '@shared/utils/format-price';
import { sampleReport } from './report.testing';

describe('report sheets', () => {
  it('builds the five sheets that the screen preview and both files share', () => {
    const sheets = reportSheets(sampleReport());
    expect(sheets.map((sheet) => sheet.title)).toEqual(['Resumen', 'Ventas por día', 'Productos vendidos', 'Pedidos por estado', 'Inventario']);
    expect(sheets.every((sheet) => sheet.rows.every((row) => row.length === sheet.columns.length))).toBe(true);
    const text = (title: string) => sheets.find((sheet) => sheet.title === title)!.rows.map((row) => row.map(cellText).join(' | '));
    expect(text('Resumen')).toContain(`Total vendido | ${CURRENCY_SYMBOL} 550.00`);
    expect(text('Ventas por día')[0]).toBe(`01/03/2026 | 1 | ${CURRENCY_SYMBOL} 450.00`);
    expect(text('Productos vendidos')[0]).toBe(`Blusa | M | 3 | ${CURRENCY_SYMBOL} 300.00`);
    expect(text('Pedidos por estado')).toEqual([`Aprobado | 2 | ${CURRENCY_SYMBOL} 550.00`, `En revisión | 1 | ${CURRENCY_SYMBOL} 250.00`]);
    expect(text('Inventario')).toEqual([`Blusa | S | 0 | ${CURRENCY_SYMBOL} 100.00 | ${CURRENCY_SYMBOL} 0.00 | Agotado | Sí`, `Blusa | M | 3 | ${CURRENCY_SYMBOL} 100.00 | ${CURRENCY_SYMBOL} 300.00 | Pocas | Sí`, `Falda | M | 10 | ${CURRENCY_SYMBOL} 250.00 | ${CURRENCY_SYMBOL} 2,500.00 | Con stock | No`]);
  });

  it('leaves the inventory out when the server does not send it', () => {
    const sheets = reportSheets({ ...sampleReport(), inventory: null });
    expect(sheets.map((sheet) => sheet.id)).toEqual(['summary', 'days', 'products', 'statuses']);
    expect(sheets[0].rows).toHaveLength(4);
  });

  it('never adds a tax line', () => {
    expect(JSON.stringify(reportSheets(sampleReport()))).not.toMatch(/ISV|Impuesto/i);
  });

  it('keeps the first column of every sheet on the left and centres the rest', () => {
    for (const sheet of reportSheets(sampleReport())) {
      expect(sheet.columns.map((_, index) => columnAlign(index))).toEqual(['left', ...sheet.columns.slice(1).map(() => 'center')]);
    }
  });
});
