import { TestBed } from '@angular/core/testing';
import { CURRENCY_SYMBOL } from '@shared/utils/format-price';
import { ReportBreakdown } from './report-breakdown';
import { sampleReport } from './report.testing';

describe('ReportBreakdown', () => {
  const draw = async (measure: 'sales' | 'stock') => {
    const fixture = TestBed.createComponent(ReportBreakdown);
    fixture.componentRef.setInput('breakdown', sampleReport().breakdown);
    fixture.componentRef.setInput('measure', measure);
    await fixture.whenStable();
    return fixture.nativeElement as HTMLElement;
  };
  const rows = (element: HTMLElement, group: string) => Array.from(element.querySelectorAll(`[data-group="${group}"] [data-sk-row]`)).map((row) => row.textContent!.replace(/\s+/g, ' ').trim());

  it('muestra las ventas de cada marca, categoría y tipo, también las que no tienen nada', async () => {
    const element = await draw('sales');
    expect(rows(element, 'brand')).toEqual([`Norte ${CURRENCY_SYMBOL} 300.00`, `Alba ${CURRENCY_SYMBOL} 0.00`]);
    expect(rows(element, 'category')).toEqual(['Mujer 3']);
    expect(element.querySelector('[data-group="brand"] .bar-fill')!.getAttribute('style')).toContain('100%');
    expect(element.querySelectorAll('sa-donut')).toHaveLength(2);
  });

  it('muestra las unidades en existencia con el mismo color para cada entrada', async () => {
    const element = await draw('stock');
    expect(rows(element, 'brand')).toEqual(['Alba 10', 'Norte 3']);
    expect(rows(element, 'type')).toEqual(['Blusa 13']);
  });

  it('puede dibujar filas de relleno que comparten nombre', async () => {
    const errors = vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    const fixture = TestBed.createComponent(ReportBreakdown);
    const row = { name: 'Nombre', units: 0, total: 0, stock: 0 };
    fixture.componentRef.setInput('breakdown', { brand: [row, row], category: [row, row], type: [row] });
    fixture.componentRef.setInput('measure', 'sales');
    await fixture.whenStable();
    expect(errors.mock.calls.flat().join(' ')).not.toContain('NG0955');
    errors.mockRestore();
  });
});
