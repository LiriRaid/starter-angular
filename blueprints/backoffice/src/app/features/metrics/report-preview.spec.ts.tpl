import { TestBed } from '@angular/core/testing';

import { PDF_PRINTER, PDF_RENDERER } from './report-pdf-view';
import { ReportPreview } from './report-preview';
import { reportSheets } from './report-sheets';
import { sampleReport } from './report.testing';

describe('ReportPreview', () => {
  const render = vi.fn(async (_file: Blob, host: HTMLElement) => host.replaceChildren(...[1, 2, 3].map(() => document.createElement('canvas'))));
  const print = vi.fn(async (_file: Blob) => undefined);
  const tool = (label: string) => document.querySelector<HTMLButtonElement>(`button[aria-label="${label}"]`);
  const area = () => document.querySelector<HTMLElement>('[data-viewer-content]')!;

  const open = async () => {
    await TestBed.configureTestingModule({ imports: [ReportPreview], providers: [{ provide: PDF_RENDERER, useValue: render }, { provide: PDF_PRINTER, useValue: print }] }).compileComponents();
    const fixture = TestBed.createComponent(ReportPreview);
    fixture.componentRef.setInput('sheets', reportSheets(sampleReport()));
    fixture.componentRef.setInput('range', { from: '2026-03-01', to: '2026-03-03' });
    fixture.componentRef.setInput('visible', true);
    await fixture.whenStable();
    return fixture;
  };
  const button = (text: string) => Array.from(document.querySelectorAll('button')).find((candidate) => candidate.textContent?.trim() === text)!;

  beforeAll(() => {
    // jsdom no desplaza: las pestañas lo piden al cambiar.
    Element.prototype.scrollTo ??= () => undefined;
    Element.prototype.scrollIntoView ??= () => undefined;
  });
  beforeEach(() => vi.clearAllMocks());

  it('dibuja el PDF que se descargaría', async () => {
    await open();
    await vi.waitFor(() => expect(render).toHaveBeenCalled());
    const [file] = render.mock.calls[0] as unknown as [Blob];
    expect(await file.slice(0, 4).text()).toBe('%PDF');
  });

  it('lo dice cuando no se puede descargar un archivo', async () => {
    const fixture = await open();
    vi.spyOn(URL, 'createObjectURL').mockImplementation(() => {
      throw new Error('no');
    });
    button('Descargar PDF').click();
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(document.querySelector('[role="alert"]')?.textContent).toContain('No se pudo crear el archivo');
    });
  });

  it('muestra el Excel hoja por hoja', async () => {
    const fixture = await open();
    button('Excel').click();
    await fixture.whenStable();
    expect(document.body.textContent).toContain('Total vendido');
    // El navegador oculta todo elemento con el atributo `unbounded`.
    expect(document.querySelector('[unbounded]')).toBeNull();
    button('Inventario').click();
    await fixture.whenStable();
    expect(document.body.textContent).toContain('Falda');
  });

  const settled = async (fixture: Awaited<ReturnType<typeof open>>) => {
    await vi.waitFor(() => expect(render).toHaveBeenCalled());
    await fixture.whenStable();
  };

  it('acerca y aleja, y ajusta la página al ancho', async () => {
    const fixture = await open();
    await settled(fixture);
    expect(area().style.getPropertyValue('--page-width')).toBe('calc(min(100%, 816px) * 1)');
    tool('Acercar')!.click();
    await fixture.whenStable();
    expect(document.body.textContent).toContain('125%');
    expect(area().style.getPropertyValue('--page-width')).toBe('calc(min(100%, 816px) * 1.25)');
    tool('Alejar')!.click();
    tool('Alejar')!.click();
    await fixture.whenStable();
    expect(document.body.textContent).toContain('75%');
    tool('Ajustar al ancho')!.click();
    await fixture.whenStable();
    expect(area().style.getPropertyValue('--page-width')).toBe('100%');
    expect(tool('Ajustar al ancho')!.getAttribute('aria-pressed')).toBe('true');
  });

  it('pasa de una página a otra', async () => {
    const scroll = vi.spyOn(Element.prototype, 'scrollIntoView');
    const fixture = await open();
    await settled(fixture);
    expect(document.body.textContent).toContain('Página 1 de 3');
    expect(tool('Página anterior')!.disabled).toBe(true);
    tool('Página siguiente')!.click();
    await fixture.whenStable();
    expect(document.body.textContent).toContain('Página 2 de 3');
    expect(scroll).toHaveBeenCalled();
  });

  it('imprime el PDF, y lo dice cuando no puede', async () => {
    const fixture = await open();
    tool('Imprimir')!.click();
    await vi.waitFor(() => expect(print).toHaveBeenCalled());
    expect(await print.mock.calls[0][0].slice(0, 4).text()).toBe('%PDF');
    print.mockRejectedValueOnce(new Error('no'));
    tool('Imprimir')!.click();
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(document.querySelector('[role="alert"]')?.textContent).toContain('No se pudo imprimir');
    });
  });

  it('puede usar toda la pantalla', async () => {
    const fixture = await open();
    const panel = () => document.querySelector<HTMLElement>('[role="dialog"]')!;
    expect(panel().style.width).toBe('min(96vw, 80rem)');
    tool('Pantalla completa')!.click();
    await fixture.whenStable();
    expect(panel().style.width).toBe('100vw');
    tool('Salir de pantalla completa')!.click();
    await fixture.whenStable();
    expect(panel().style.width).toBe('min(96vw, 80rem)');
  });

  it('ofrece zoom en las hojas de Excel, que no tienen páginas que pasar ni imprimir', async () => {
    const fixture = await open();
    button('Excel').click();
    await fixture.whenStable();
    expect(tool('Imprimir')).toBeNull();
    expect(tool('Página siguiente')).toBeNull();
    tool('Acercar')!.click();
    await fixture.whenStable();
    expect(area().style.zoom).toBe('1.25');
  });


  it('nombra cada herramienta cuando el puntero está encima', async () => {
    const fixture = await open();
    await settled(fixture);
    for (const label of ['Página anterior', 'Página siguiente', 'Alejar', 'Acercar', 'Ajustar al ancho', 'Imprimir', 'Pantalla completa']) {
      const host = tool(label)!.closest('sa-button')!;
      host.dispatchEvent(new MouseEvent('mouseenter'));
      await vi.waitFor(async () => {
        await fixture.whenStable();
        expect(document.body.textContent).toContain(label);
      });
      host.dispatchEvent(new MouseEvent('mouseleave'));
    }
  });
});
