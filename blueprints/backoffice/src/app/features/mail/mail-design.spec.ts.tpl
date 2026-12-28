import { TestBed, type ComponentFixture } from '@angular/core/testing';

import { MailDesign } from './mail-design';

describe('MailDesign, un correo de fuera', () => {
  let fixture: ComponentFixture<MailDesign>;
  const element = (): HTMLElement => fixture.nativeElement;
  const frame = (): HTMLIFrameElement => element().querySelector('iframe')!;
  const inside = (): Document => new DOMParser().parseFromString(frame().srcdoc, 'text/html');
  const render = async (html: string): Promise<void> => {
    fixture = TestBed.createComponent(MailDesign);
    fixture.componentRef.setInput('html', html);
    fixture.componentRef.setInput('external', true);
    await fixture.whenStable();
  };

  it('conserva los colores de la página con la que llegó, para que el texto claro se siga leyendo', async () => {
    await render('<html><body bgcolor="#111111" text="#eeeeee" style="margin:4px" class="promo" onload="x()"><p>Oferta</p></body></html>');
    const body = inside().body;
    expect(body.getAttribute('style')).toContain('background:#111111');
    expect(body.getAttribute('style')).toContain('color:#eeeeee');
    expect(body.getAttribute('style')).toContain('margin:4px');
    expect(body.className).toBe('promo');
    expect(body.hasAttribute('onload')).toBe(false);
  });

  it('abre cada enlace aparte, nunca dentro de la burbuja', async () => {
    await render('<a target="_self" rel="opener" href="https://otro.test">Ver</a>');
    const link = inside().querySelector('a')!;
    expect([link.getAttribute('target'), link.getAttribute('rel')]).toEqual(['_blank', 'noopener noreferrer']);
  });

  it('ofrece las imágenes como sea que estén escritas, y las pide por https', async () => {
    for (const html of ['<table background="http://x.test/a.png"></table>', '<img src="//x.test/a.png">', '<img srcset="http://x.test/a.png 2x">', '<div style="background:url(&quot;http://x.test/a.png&quot;)">a</div>', '<style>p{background:url(//x.test/a.png)}</style><p>a</p>']) {
      await render(html);
      expect(element().querySelector('button'), html).not.toBeNull();
      expect(frame().srcdoc, html).toContain('https://x.test/a.png');
      expect(frame().srcdoc, html).not.toContain('http://x.test');
    }
  });

  it('no ofrece nada cuando no hay nada que descargar', async () => {
    await render('<p>Hola <a href="https://x.test">aquí</a></p><img src="cid:logo">');
    expect(element().querySelector('button')).toBeNull();
  });

  it('dice al hilo su tamaño una sola vez, para que mostrar las imágenes no lo mueva', async () => {
    await render('<img src="https://x.test/a.png">');
    let told = 0;
    fixture.componentInstance.sized.subscribe(() => told++);
    const load = async (URL = 'about:srcdoc') => {
      Object.defineProperty(frame(), 'contentDocument', { configurable: true, value: { URL, documentElement: { scrollHeight: 300 } } });
      frame().dispatchEvent(new Event('load'));
      await fixture.whenStable();
    };
    // El navegador avisa primero de la página en blanco: el aviso no se gasta en ella.
    await load('about:blank');
    expect(told).toBe(0);
    await load();
    element().querySelector('button')!.click();
    await fixture.whenStable();
    await load();
    expect(told).toBe(1);
  });

  it('tampoco deja que un correo del negocio descargue de ningún sitio', async () => {
    fixture = TestBed.createComponent(MailDesign);
    fixture.componentRef.setInput('html', '<img src="https://rastreo.test/a.png">');
    await fixture.whenStable();
    expect(frame().srcdoc).toContain("default-src 'none'");
    expect(frame().srcdoc).toContain("img-src data: 'self' ");
    expect(frame().srcdoc).not.toContain('img-src data: https:');
  });
});
