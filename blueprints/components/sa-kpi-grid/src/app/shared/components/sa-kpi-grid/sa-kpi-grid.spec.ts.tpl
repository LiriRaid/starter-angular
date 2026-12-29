import { TestBed } from '@angular/core/testing';
import { SaKpiGrid, type SaKpi } from './sa-kpi-grid';

const KPIS: readonly SaKpi[] = [
  { id: 'sales', label: 'Ventas', value: '1 250', meta: '+12 % este mes', live: true, icon: 'TrendingUp' },
  { label: 'Pendientes', value: 4, meta: 'Por revisar', icon: 'Clock' },
];

describe('SaKpiGrid', () => {
  it('dibuja una tarjeta por cifra con su etiqueta, valor y detalle', async () => {
    const fixture = TestBed.createComponent(SaKpiGrid);
    fixture.componentRef.setInput('items', KPIS);
    await fixture.whenStable();
    const cards = (fixture.nativeElement as HTMLElement).querySelectorAll<HTMLElement>('.admin-kpi-card');
    expect(cards).toHaveLength(2);
    expect(cards[0]?.dataset['kpi']).toBe('sales');
    expect(cards[0]?.textContent).toContain('Ventas');
    expect(cards[0]?.textContent).toContain('1 250');
    expect(cards[1]?.textContent).toContain('Por revisar');
  });

  it('marca como en carga solo el detalle que viene de los datos', async () => {
    const fixture = TestBed.createComponent(SaKpiGrid);
    fixture.componentRef.setInput('items', KPIS);
    await fixture.whenStable();
    const metas = (fixture.nativeElement as HTMLElement).querySelectorAll('.admin-kpi-card > div > span:last-child');
    expect(metas[0]?.hasAttribute('data-sk-dynamic')).toBe(true);
    expect(metas[1]?.hasAttribute('data-sk-dynamic')).toBe(false);
  });
});
