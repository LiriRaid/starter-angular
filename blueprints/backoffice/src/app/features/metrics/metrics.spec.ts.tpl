import { TestBed } from '@angular/core/testing';
import { CURRENCY_SYMBOL } from '@shared/utils/format-price';
import { provideRouter } from '@angular/router';

import { ReportsService } from '@features/metrics/services/reports.service';
import { SessionService } from '@core/session/session.service';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { Metrics } from './metrics';
import { sampleReport } from './report.testing';

describe('Metrics', () => {
  const reports = { sales: vi.fn(async () => sampleReport()) };

  const create = async (allowed = true) => {
    await TestBed.configureTestingModule({
      imports: [Metrics],
      providers: [provideRouter([]), { provide: ReportsService, useValue: reports }, { provide: SessionService, useValue: { hasPermission: () => allowed } }],
    }).compileComponents();
    const fixture = TestBed.createComponent(Metrics);
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    const click = async (text: string) => {
      Array.from(element.querySelectorAll('button')).find((button) => button.textContent?.trim().includes(text))!.click();
      await fixture.whenStable();
    };
    return { fixture, element, click };
  };

  beforeEach(() => vi.clearAllMocks());

  it('conserva las fechas de las cifras en pantalla mientras otro periodo sigue en camino', async () => {
    const { fixture, element, click } = await create();
    const loaded = fixture.componentInstance['loaded']();
    reports.sales.mockReturnValueOnce(new Promise<never>(() => undefined));
    await click('Mes pasado');
    expect(fixture.componentInstance['loaded']()).toEqual(loaded);
    expect(element.querySelector('[data-kpi="total"]')?.textContent).toContain(`${CURRENCY_SYMBOL} 550.00`);
  });

  it('mueve la otra fecha cuando el periodo pasaría de un año, y dice por qué', async () => {
    const { fixture, element, click } = await create();
    await click('Elegir fechas');
    fixture.componentInstance['setDate']('from', '2020-01-01');
    await fixture.whenStable();
    const [from, to] = reports.sales.mock.lastCall as unknown as [string, string];
    expect([from, to]).toEqual(['2020-01-01', '2021-01-01']);
    expect(element.textContent).toContain('un año como máximo');
  });

  it('cubre la línea de existencias y el mejor día mientras las primeras cifras vienen en camino', async () => {
    reports.sales.mockReturnValueOnce(new Promise<never>(() => undefined));
    const { element } = await create();
    const covered = Array.from(element.querySelectorAll('.sa-skr-loading [data-sk-dynamic]'), (piece) => piece.textContent ?? '');
    // Las palabras son fijas y se ven; lo cubierto son las cifras.
    expect(element.textContent).toContain('a precio de venta');
    expect(covered.some((text) => text.includes('a precio de venta'))).toBe(false);
    expect(covered.some((text) => text.trim().startsWith(`${CURRENCY_SYMBOL} `))).toBe(true);
  });

  it('oculta el inventario a quien no puede ver la tienda', async () => {
    reports.sales.mockResolvedValueOnce({ ...sampleReport(), inventory: null });
    const { element } = await create();
    expect(element.querySelector('[data-inventory]')).toBeNull();
    expect(element.querySelector('[data-kpi="total"]')).not.toBeNull();
  });

  it('abre con las ventas de hoy', async () => {
    const { element } = await create();
    const [first, last] = reports.sales.mock.lastCall as unknown as [string, string];
    expect(first).toBe(last);
    expect(element.querySelector('[data-kpi="total"]')?.textContent).toContain(`${CURRENCY_SYMBOL} 550.00`);
    expect(element.querySelector('[data-kpi="orders"]')?.textContent).toContain('2');
    expect(element.querySelectorAll('[data-day]')).toHaveLength(3);
    expect(element.textContent).not.toMatch(/ISV\s*:/);
  });

  it('vuelve a leer cuando cambia el periodo', async () => {
    const { click } = await create();
    await click('Este mes');
    const [from, to] = reports.sales.mock.lastCall as unknown as [string, string];
    expect(from).toMatch(/-01$/);
    expect(to >= from).toBe(true);
  });

  it('filtra el inventario a las tallas agotadas', async () => {
    const { element, click } = await create();
    expect(element.querySelectorAll('[data-inventory] tbody tr')).toHaveLength(3);
    await click('Agotadas');
    expect(element.querySelectorAll('[data-inventory] tbody tr')).toHaveLength(1);
  });

  it('no pide nada sin permiso para ver los pedidos', async () => {
    const { element } = await create(false);
    expect(reports.sales).not.toHaveBeenCalled();
    expect(element.textContent).toContain('No tienes permiso');
  });

  it('lo dice cuando no se puede leer el reporte, y deja reintentar', async () => {
    reports.sales.mockRejectedValueOnce(new Error('No se pudo cargar el reporte.'));
    const { element, click } = await create();
    expect(element.querySelector('[role="alert"]')?.textContent).toContain('No se pudo cargar el reporte.');
    await click('Reintentar');
    expect(element.querySelector('[data-kpi="total"]')).not.toBeNull();
  });

  it('se llama Métricas y dibuja las ventas y el stock por marca, categoría y tipo', async () => {
    const { element } = await create();
    expect(element.querySelector('h1')?.textContent).toContain('Métricas');
    expect(element.querySelectorAll('__PREFIX__-report-breakdown')).toHaveLength(2);
  });

  it('dibuja las cifras y filas anunciadas mientras carga el primer reporte', async () => {
    reports.sales.mockReturnValueOnce(new Promise<never>(() => undefined));
    await TestBed.configureTestingModule({ imports: [Metrics], providers: [provideRouter([]), { provide: ReportsService, useValue: reports }, { provide: SessionService, useValue: { hasPermission: () => true } }] }).compileComponents();
    TestBed.inject(SkeletonHintsStore).set({ metrics: { summary: 1, 'summary:0:total': 1500, 'summary:0:orders': 4, brand: 3 } });
    const fixture = TestBed.createComponent(Metrics);
    fixture.detectChanges();
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('[data-kpi="total"]')!.textContent).toContain(`${CURRENCY_SYMBOL} 1,500.00`);
    expect(element.querySelectorAll('[data-group="brand"] [data-sk-row]')).toHaveLength(6);
    expect(element.querySelector('[data-metrics]')!.classList).toContain('sa-skr-loading');
  });
});
