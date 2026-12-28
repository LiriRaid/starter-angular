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

describe('StorePageFrame, the letter of the name', () => {
  // El pie va aparte del header: la letra elegida en el header viaja como variable de la página.
  it('writes the name in the footer with the letter chosen in the header', async () => {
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

describe('StorePageFrame, a wide page', () => {
  // La ficha o la marca, cargando, miden poco: sin esto el footer asoma a media pantalla y luego baja.
  it('is at least as tall as the screen, so the footer does not show while it loads', async () => {
    await TestBed.configureTestingModule({ imports: [StorePageFrame], providers: [provideRouter([])] }).compileComponents();
    const fixture = TestBed.createComponent(StorePageFrame);
    fixture.componentRef.setInput('sections', []);
    fixture.componentRef.setInput('look', FACTORY_STORE_LOOK);
    await fixture.whenStable();
    const styles = Array.from(document.querySelectorAll('style')).map((style) => style.textContent ?? '').join('\n');
    expect(styles).toMatch(/\.store-page-body\[data-wide\][^{]*\{[^}]*min-height: 100dvh/);
  });
});

describe('StorePageFrame, a short and fixed page', () => {
  it('sits in the middle of the page, a bit wider than the rest', async () => {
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

describe('StorePageFrame, the header', () => {
  // Pegado dentro de una caja de su mismo alto no se queda: lo que se pega es esa caja.
  it('stays at the top while the page goes down, as on the pages of the design', async () => {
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
  it('puts the header and the footer of the store around the page, and nothing else of the home', async () => {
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
