import { TestBed } from '@angular/core/testing';
import { provideRouter, Router } from '@angular/router';
import { RouterTestingHarness } from '@angular/router/testing';
import { DOC_PAGES, DOC_SECTIONS } from './docs.data';
import { DOCS_ROUTES } from './docs.routes';

/** Dibujar estas páginas es lento en un equipo cargado: los 5 s por defecto no bastan. */
const SLOW_RENDER_MS = 20_000;

describe('Docs', () => {
  /** Un router con la documentación, y una forma de abrir una de sus páginas y obtener lo dibujado. */
  const setup = async () => {
    TestBed.configureTestingModule({ providers: [provideRouter([{ path: 'docs', children: DOCS_ROUTES }])] });
    const harness = await RouterTestingHarness.create();
    const open = async (url: string): Promise<HTMLElement> => {
      await harness.navigateByUrl(url);
      harness.detectChanges();
      return harness.routeNativeElement as HTMLElement;
    };
    return { open };
  };

  it('abre la primera página en /docs', async () => {
    const { open } = await setup();
    const page = await open('/docs');
    expect(TestBed.inject(Router).url).toBe('/docs/bulletin');
    expect(page.querySelector('.docs')?.classList.contains('py-6')).toBe(false);
    expect(page.querySelector('h1')?.textContent).toContain('Boletín del proyecto');
    for (const heading of ['Arquitectura', 'Tecnologías', 'Convenciones']) expect(page.textContent).toContain(heading);
  }, SLOW_RENDER_MS);

  it('dibuja la página que nombra la ruta, en todas las páginas', async () => {
    const { open } = await setup();
    for (const doc of DOC_PAGES) {
      const page = await open(`/docs/${doc.id}`);
      expect(page.querySelector('h1')?.textContent, doc.id).toContain(doc.title);
      expect(page.querySelector(`[data-page="${doc.id}"]`), doc.id).not.toBeNull();
    }
  }, SLOW_RENDER_MS);

  it('lista todas las páginas en el menú lateral y marca la que está abierta', async () => {
    const { open } = await setup();
    const page = await open('/docs/components');
    const links = Array.from(page.querySelectorAll('nav [data-link]'));
    expect(links.map((link) => link.getAttribute('data-link'))).toEqual(DOC_PAGES.map((doc) => doc.id));
    expect(links.filter((link) => link.classList.contains('docs-link--active')).map((link) => link.getAttribute('data-link'))).toEqual(['components']);
    expect(Array.from(page.querySelectorAll('nav h2')).map((heading) => heading.textContent?.trim())).toEqual(DOC_SECTIONS.map((section) => section.label));
  });

  it('deja fijos el índice y el título para que solo baje el contenido', async () => {
    const { open } = await setup();
    const page = await open('/docs/bulletin');
    expect(page.querySelector('nav')?.classList).toContain('docs-nav');
    expect(page.querySelector('header')?.classList).toContain('docs-title');
  });

  it('muestra los tutoriales como pasos numerados con su código', async () => {
    const { open } = await setup();
    const page = await open('/docs/tutorials');
    const steps = page.querySelectorAll('ol > li');
    expect(steps.length).toBeGreaterThan(3);
    expect(steps[0].textContent).toContain('1');
    expect(page.textContent).toContain('sa generate feature products');
    expect(page.querySelectorAll('pre code').length).toBeGreaterThan(0);
  });

  it('va a la página anterior y a la siguiente desde el pie de la página', async () => {
    const { open } = await setup();
    const middle = await open('/docs/design-base');
    expect(middle.querySelector('.docs-prev')?.textContent).toContain('Primeros pasos');
    expect(middle.querySelector('.docs-next')?.textContent).toContain('Componentes nativos');

    const first = await open('/docs/bulletin');
    expect(first.querySelector('.docs-prev')).toBeNull();
  });

  it('habla de Starter Angular y de este proyecto, no de enlaces de Angular', async () => {
    const { open } = await setup();
    const page = await open('/docs/getting-started');
    expect(page.textContent).toContain('Starter Angular');
    expect(page.textContent).toContain('__PROJECT_NAME__');
    const hrefs = Array.from(page.querySelectorAll('a')).map((link) => link.getAttribute('href') ?? '');
    expect(hrefs.some((href) => href.includes('angular.dev'))).toBe(false);
  });
});
