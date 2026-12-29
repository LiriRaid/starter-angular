import { DeferBlockState, TestBed } from '@angular/core/testing';
import { ActivatedRoute, convertToParamMap } from '@angular/router';
import { of } from 'rxjs';

import { createSection, type SectionTypeId } from '@shared/store-design/store-design';
import { StoreDocumentSource } from '@shared/storefront/store-document';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { SITE_NAME } from '@shared/storefront/store-site';
import { Home } from './home';

const render = async (stored: unknown): Promise<HTMLElement> => {
  TestBed.configureTestingModule({
    imports: [Home],
    providers: [{ provide: StoreDocumentSource, useValue: { load: () => Promise.resolve(stored) } }],
  });
  await TestBed.inject(StorefrontService).load();
  const fixture = TestBed.createComponent(Home);
  await fixture.whenStable();
  return fixture.nativeElement as HTMLElement;
};

const drawn = (element: HTMLElement): (string | undefined)[] => Array.from(element.querySelectorAll<HTMLElement>('[data-store-section]')).map((node) => node.dataset['storeSection']);

/** Una portada de muestra: un header con el botón de claro y oscuro y una sección de cada clase, con los valores de fábrica de cada tipo. */
const SAMPLE_SECTIONS: readonly SectionTypeId[] = ['header', 'carousel', 'text', 'catalog', 'image-with-text', 'collection-list', 'product-carousel', 'footer'];
const SAMPLE_STORE_DOCUMENT = { storeDesign: { theme: { visitorSwitch: true }, sections: SAMPLE_SECTIONS.map((type) => createSection(type, type)) } };

describe('Home', () => {
  it('usa el acento de la tienda en la barra de desplazamiento del documento y la restaura al destruirse', async () => {
    await render({ storeDesign: { sections: [createSection('header', 'header')] } });
    expect(document.documentElement.style.getPropertyValue('--store-scrollbar-thumb')).not.toBe('');
    expect(document.documentElement.classList.contains('store-scrollbar-root')).toBe(true);
    TestBed.resetTestingModule();
    expect(document.documentElement.style.getPropertyValue('--store-scrollbar-thumb')).toBe('');
    expect(document.documentElement.classList.contains('store-scrollbar-root')).toBe(false);
  });

  it('muestra un estado de preparación diseñado sin insertar secciones de demostración', async () => {
    const element = await render({ storeDesign: { sections: [] } });
    expect(drawn(element)).toEqual([]);
    expect(element.textContent).toContain('Algo bueno está por llegar');
    expect(element.querySelector('[data-store-empty]')).not.toBeNull();
    expect(element.querySelector('.state-brand sa-avatar')).not.toBeNull();
    expect(element.querySelector('button[aria-label="Activar modo oscuro"]')).not.toBeNull();
    expect(element.textContent).not.toContain('Todos los derechos reservados');
  });

  it('distingue los errores de conexión y ofrece reintentar', async () => {
    TestBed.configureTestingModule({
      imports: [Home],
      providers: [
        {
          provide: StoreDocumentSource,
          useValue: {
            load: () => Promise.reject(new Error('offline')),
          },
        },
      ],
    });
    await TestBed.inject(StorefrontService).load();
    const fixture = TestBed.createComponent(Home);
    await fixture.whenStable();
    expect(fixture.nativeElement.querySelector('[role="alert"]')).not.toBeNull();
    expect(fixture.nativeElement.textContent).toContain('Volvamos a intentarlo');
    expect(fixture.nativeElement.querySelector('.retry-button').textContent).toContain('Reintentar');
  });
  afterEach(() => document.documentElement.classList.remove('dark'));

  it('dibuja las secciones del diseño publicado en orden, sin las ocultas ni los tipos que no conoce', async () => {
    const hidden = { ...createSection('footer', 'n'), visible: false };
    const element = await render({
      storeDesign: {
        sections: [createSection('text', 't'), { id: 'x', type: 'countdown', settings: {} }, hidden, createSection('header', 'h')],
      },
    });
    expect(drawn(element)).toEqual(['h', 't']);
    expect(element.querySelector('[data-store-section="h"] sa-site-header')).not.toBeNull();
  });

  it('mantiene configurable el nombre de la cabecera mientras la marca de alrededor sigue en mayúsculas', async () => {
    const header = createSection('header', 'header-brand');
    const element = await render({
      storeDesign: {
        sections: [{ ...header, settings: { ...header.settings, brand: 'Mi tienda', logoUrl: '' } }],
      },
    });
    expect(element.querySelector('.sa-site-header-name')?.textContent?.trim()).toBe('Mi tienda');
    expect(element.textContent).not.toContain('Todos los derechos reservados');
    // La portada se titula con el nombre de la tienda.
    expect(document.title).toBe(SITE_NAME);
  });

  it('toma la línea de derechos de la sección del pie, en cada página de la tienda', async () => {
    const footer = createSection('footer', 'f');
    TestBed.configureTestingModule({
      imports: [Home],
      providers: [{ provide: StoreDocumentSource, useValue: { load: () => Promise.resolve({ storeDesign: { sections: [createSection('text', 't'), { ...footer, settings: { ...footer.settings, brand: 'Mi tienda' } }] } }) } }],
    });
    await TestBed.inject(StorefrontService).load();
    const fixture = TestBed.createComponent(Home);
    await fixture.whenStable();
    for (const block of await fixture.getDeferBlocks()) await block.render(DeferBlockState.Complete);
    const element = fixture.nativeElement as HTMLElement;
    expect(drawn(element)).toEqual(['t', 'f']);
    expect(element.textContent?.match(/Todos los derechos reservados/g)).toHaveLength(1);
    expect(element.querySelector('.store-footer-legal')?.textContent).toContain('MI TIENDA');
  });

  it('dibuja un inicio con una sección de cada clase', async () => {
    const element = await render(SAMPLE_STORE_DOCUMENT);
    expect(drawn(element)).toEqual(SAMPLE_SECTIONS);
  });

  it('pinta la página en el modo de la tienda', async () => {
    const element = await render({
      storeDesign: { theme: { defaultMode: 'dark' }, sections: [createSection('text', 't')] },
    });
    expect(document.documentElement.classList.contains('dark')).toBe(true);
    expect((element.querySelector('.store-page') as HTMLElement).style.getPropertyValue('--dark-store-bg')).toBe('#161412');
  });
});

describe('encabezado del inicio', () => {
  const heading = async (page: string): Promise<string | undefined> => {
    TestBed.configureTestingModule({
      imports: [Home],
      providers: [
        { provide: StoreDocumentSource, useValue: { load: () => Promise.resolve(SAMPLE_STORE_DOCUMENT) } },
        { provide: ActivatedRoute, useValue: { snapshot: { paramMap: convertToParamMap({ page }) }, paramMap: of(convertToParamMap({ page })) } },
      ],
    });
    await TestBed.inject(StorefrontService).load();
    const fixture = TestBed.createComponent(Home);
    await fixture.whenStable();
    return (fixture.nativeElement as HTMLElement).querySelector('h1.sr-only')?.textContent?.trim();
  };

  // Una prueba por página: reiniciar el módulo a mitad pierde los iconos que registra el arranque de las pruebas.
  it.each([
    ['home', `Tienda en línea ${SITE_NAME}`],
    ['store', 'Todos los productos'],
  ])('nombra lo que vende %s para Google y los lectores de pantalla, sin cambiar el diseño', async (page, title) => {
    expect(await heading(page)).toBe(title);
  });
});

describe('colores del inicio', () => {
  afterEach(() => document.documentElement.classList.remove('dark'));

  it('llevan también ambos modos, así su propio fondo nunca muestra el otro', async () => {
    const element = await render(SAMPLE_STORE_DOCUMENT);
    const main = element.querySelector<HTMLElement>('main.home')!;
    expect(main.style.getPropertyValue('--store-bg')).toBe('');
    expect(main.style.getPropertyValue('--dark-store-bg')).toBe('#161412');
    document.documentElement.classList.add('dark');
    const rules = Array.from(document.styleSheets).flatMap((sheet) => Array.from(sheet.cssRules));
    expect(rules.some((rule) => rule instanceof CSSStyleRule && rule.selectorText.includes('.dark') && !!rule.style.getPropertyValue('--store-bg') && main.matches(rule.selectorText))).toBe(true);
  });
});
