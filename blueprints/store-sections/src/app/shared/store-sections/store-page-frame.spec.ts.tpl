import { Component, signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { createSection } from '@shared/store-design/store-design';
import { FACTORY_STORE_LOOK } from '@shared/store-design/store-theme';
import { StorePageFrame } from './store-page-frame';

@Component({
  imports: [StorePageFrame],
  template: '<__PREFIX__-store-page-frame [sections]="sections()" [look]="look" [preview]="true"><h1>Tu cuenta</h1></__PREFIX__-store-page-frame>',
})
class Host {
  readonly look = FACTORY_STORE_LOOK;
  readonly sections = signal([createSection('header', 'header'), createSection('text', 'intro'), createSection('footer', 'footer')]);
}

describe('StorePageFrame, la letra del nombre', () => {
  // El pie va aparte del header: la letra elegida en el header viaja como variable de la página.
  it('escribe el nombre en el pie con la letra elegida en la cabecera', async () => {
    await TestBed.configureTestingModule({ imports: [StorePageFrame], providers: [provideRouter([])] }).compileComponents();
    const fixture = TestBed.createComponent(StorePageFrame);
    const header = createSection('header', 'header');
    const show = async (brandFont: string) => {
      fixture.componentRef.setInput('sections', [{ ...header, settings: { ...header.settings, brandFont } }, createSection('footer', 'footer')]);
      fixture.componentRef.setInput('look', FACTORY_STORE_LOOK);
      await fixture.whenStable();
      return (fixture.nativeElement as HTMLElement).style.getPropertyValue('--store-brand-font');
    };
    expect(await show('playfair')).toContain('Store Playfair');
    expect(await show('inter')).toBe('');
    const styles = Array.from(document.querySelectorAll('style'), (style) => style.textContent ?? '').join('\n');
    expect(styles).toMatch(/\.store-footer-brand[^{]*span[^{]*\{[^}]*font-family: var\(--store-brand-font, inherit\)/);
  });
});

describe('StorePageFrame, una página ancha', () => {
  // La ficha o la marca, cargando, miden poco: sin esto el footer asoma a media pantalla y luego baja.
  it('es al menos tan alta como la pantalla, para que el pie no se vea mientras carga', async () => {
    await TestBed.configureTestingModule({ imports: [StorePageFrame], providers: [provideRouter([])] }).compileComponents();
    const fixture = TestBed.createComponent(StorePageFrame);
    fixture.componentRef.setInput('sections', []);
    fixture.componentRef.setInput('look', FACTORY_STORE_LOOK);
    await fixture.whenStable();
    const styles = Array.from(document.querySelectorAll('style')).map((style) => style.textContent ?? '').join('\n');
    expect(styles).toMatch(/\.store-page-body\[data-wide\][^{]*\{[^}]*min-height: 100dvh/);
  });
});

describe('StorePageFrame, una página corta y fija', () => {
  it('queda en el centro de la página, un poco más ancha que el resto', async () => {
    await TestBed.configureTestingModule({ imports: [StorePageFrame], providers: [provideRouter([])] }).compileComponents();
    const fixture = TestBed.createComponent(StorePageFrame);
    fixture.componentRef.setInput('sections', []);
    fixture.componentRef.setInput('look', FACTORY_STORE_LOOK);
    fixture.componentRef.setInput('fit', true);
    fixture.componentRef.setInput('centered', true);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelector('.store-page-body')!.hasAttribute('data-centered')).toBe(true);
    const styles = Array.from(document.querySelectorAll('style'), (style) => style.textContent ?? '').join('\n');
    expect(styles).toMatch(/\.store-page-body\[data-centered\][^{]*\{[^}]*46rem[^}]*justify-content: center/);
  });
});

describe('StorePageFrame, la cabecera', () => {
  // Pegado dentro de una caja de su mismo alto no se queda: lo que se pega es esa caja.
  it('se queda arriba mientras la página baja, como en las páginas del diseño', async () => {
    await TestBed.configureTestingModule({ imports: [StorePageFrame], providers: [provideRouter([])] }).compileComponents();
    const fixture = TestBed.createComponent(StorePageFrame);
    fixture.componentRef.setInput('sections', []);
    fixture.componentRef.setInput('look', FACTORY_STORE_LOOK);
    await fixture.whenStable();
    const styles = Array.from(document.querySelectorAll('style'), (style) => style.textContent ?? '').join('\n');
    expect(styles).toMatch(/app-store-sections[^{}]*:first-child[^{}]*\{[^}]*position: sticky/);
    // Pegada no lleva su relleno ni su fondo: lo que pasa por detrás se ve, como en las páginas del diseño.
    expect(styles).toMatch(/first-child[^{}]*\.store-page[^{}]*\{[^}]*padding-bottom: 0;\s*background: transparent/);
  });
});

describe('StorePageFrame', () => {
  it('pone la cabecera y el pie de la tienda alrededor de la página, y nada más del inicio', async () => {
    await TestBed.configureTestingModule({ imports: [Host], providers: [provideRouter([])] }).compileComponents();
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    const frame = element.querySelector('__PREFIX__-store-page-frame')!;
    const parts = Array.from(frame.children);

    expect(parts.map((part) => part.tagName.toLowerCase())).toEqual(['__PREFIX__-store-sections', 'div', '__PREFIX__-store-sections']);
    expect(parts[1].querySelector('h1')?.textContent).toBe('Tu cuenta');
    expect(element.querySelector('sa-site-header')).not.toBeNull();
    expect(element.querySelector('footer')).not.toBeNull();
    expect(element.querySelector('[data-store-section="intro"]')).toBeNull();
  });
});
