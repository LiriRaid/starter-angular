import { Component, signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { StorePhoto } from './store-photo';

@Component({ imports: [StorePhoto], template: '<span class="frame"><img [appStorePhoto]="src()" [photoChange]="change()" alt="Producto" /></span>' })
class Host {
  readonly src = signal('https://cdn.test/a.webp');
  readonly change = signal('fade');
}

describe('StorePhoto', () => {
  const render = async (arrived: boolean) => {
    const complete = vi.spyOn(HTMLImageElement.prototype, 'complete', 'get').mockReturnValue(arrived);
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    return { fixture, complete, frame: element.querySelector('.frame')!, img: element.querySelector('img')! };
  };
  afterEach(() => vi.restoreAllMocks());

  it('muestra un contorno en el sitio de una foto hasta que llega', async () => {
    const { frame, img } = await render(false);
    expect(img.getAttribute('src')).toBe('https://cdn.test/a.webp');
    expect(img.classList).toContain('store-photo');
    expect(frame.classList).toContain('is-photo-loading');
    img.dispatchEvent(new Event('load'));
    expect(frame.classList).not.toContain('is-photo-loading');
  });

  it('marca la foto cuando ya ha llegado, para que su sitio conserve el color del tema hasta entonces', async () => {
    const waiting = await render(false);
    expect(waiting.img.hasAttribute('data-arrived')).toBe(false);
    waiting.img.dispatchEvent(new Event('error'));
    expect(waiting.img.hasAttribute('data-arrived')).toBe(false);
    waiting.img.dispatchEvent(new Event('load'));
    expect(waiting.img.hasAttribute('data-arrived')).toBe(true);
    // Una rota también se da por completa: sin ancho no llegó.
    const width = vi.spyOn(HTMLImageElement.prototype, 'naturalWidth', 'get');
    for (const [pixels, marked] of [[0, false], [1254, true]] as const) {
      TestBed.resetTestingModule();
      width.mockReturnValue(pixels);
      expect((await render(true)).img.hasAttribute('data-arrived')).toBe(marked);
    }
  });

  /** Un navegador que anima: la foto nueva se pide aparte y las animaciones terminan cuando la prueba quiere. */
  const animating = () => {
    const asked: { src: string; onload: () => void }[] = [];
    vi.stubGlobal('Image', class { onload = (): void => undefined; onerror = (): void => undefined; set src(value: string) { asked.push({ src: value, onload: () => this.onload() }); } });
    const played: { frames: Keyframe[]; onfinish: (() => void) | null }[] = [];
    HTMLElement.prototype.animate = function (frames: Keyframe[]) {
      const animation = { frames, onfinish: null as (() => void) | null };
      played.push(animation);
      return animation as unknown as Animation;
    } as typeof HTMLElement.prototype.animate;
    return { asked, played };
  };
  afterEach(() => {
    delete (HTMLElement.prototype as { animate?: unknown }).animate;
    vi.unstubAllGlobals();
  });

  it('conserva la foto en pantalla hasta que se descarga la siguiente, y después funde la vieja', async () => {
    const { asked, played } = animating();
    const { frame, img, fixture } = await render(true);
    fixture.componentInstance.src.set('https://cdn.test/b.webp');
    await fixture.whenStable();
    expect(img.getAttribute('src')).toBe('https://cdn.test/a.webp');
    asked[0]!.onload();
    expect(img.getAttribute('src')).toBe('https://cdn.test/b.webp');
    const old = frame.querySelectorAll('img')[1]!;
    expect([old.getAttribute('src'), old.getAttribute('aria-hidden'), old.alt]).toEqual(['https://cdn.test/a.webp', 'true', '']);
    expect(played.at(-1)!.frames.at(-1)).toEqual({ opacity: 0 });
    played.at(-1)!.onfinish!();
    expect(frame.querySelectorAll('img')).toHaveLength(1);
  });

  it('desliza la nueva cuando se pide, y cambia al momento sin animación', async () => {
    const { asked, played } = animating();
    const { img, fixture } = await render(true);
    fixture.componentInstance.change.set('slide');
    fixture.componentInstance.src.set('https://cdn.test/b.webp');
    await fixture.whenStable();
    asked[0]!.onload();
    expect(played[0]!.frames[0]).toEqual({ transform: 'translateX(100%)' });
    fixture.componentInstance.change.set('none');
    fixture.componentInstance.src.set('https://cdn.test/c.webp');
    await fixture.whenStable();
    expect(img.getAttribute('src')).toBe('https://cdn.test/c.webp');
    expect(asked).toHaveLength(1);
  });

  it('muestra solo la última foto pedida cuando se eligen varias deprisa', async () => {
    const { asked } = animating();
    const { img, fixture } = await render(true);
    for (const name of ['b', 'c']) {
      fixture.componentInstance.src.set(`https://cdn.test/${name}.webp`);
      await fixture.whenStable();
    }
    asked[1]!.onload();
    asked[0]!.onload();
    expect(img.getAttribute('src')).toBe('https://cdn.test/c.webp');
  });

  it('cambia al momento con las animaciones del panel apagadas', async () => {
    const { asked } = animating();
    document.documentElement.setAttribute('data-animations', 'off');
    const { img, fixture } = await render(true);
    fixture.componentInstance.src.set('https://cdn.test/b.webp');
    await fixture.whenStable();
    expect([img.getAttribute('src'), asked.length]).toEqual(['https://cdn.test/b.webp', 0]);
    document.documentElement.removeAttribute('data-animations');
  });

  it('no anima una foto hacia sí misma cuando el visitante vuelve atrás antes de que llegue la siguiente', async () => {
    const { asked, played } = animating();
    const { fixture } = await render(true);
    for (const name of ['b', 'a']) {
      fixture.componentInstance.src.set(`https://cdn.test/${name}.webp`);
      await fixture.whenStable();
    }
    asked.forEach((request) => request.onload());
    expect(played).toHaveLength(0);
  });

  it('mantiene una sola copia saliente cada vez, sobre un marco que la sujeta', async () => {
    const { asked } = animating();
    const { frame, fixture } = await render(true);
    for (const name of ['b', 'c']) {
      fixture.componentInstance.src.set(`https://cdn.test/${name}.webp`);
      await fixture.whenStable();
      asked.at(-1)!.onload();
    }
    expect(Array.from(frame.querySelectorAll('img'), (image) => image.getAttribute('src'))).toEqual(['https://cdn.test/c.webp', 'https://cdn.test/b.webp']);
    expect((frame as HTMLElement).style.position).toBe('relative');
  });

  it('deja como está una foto que ya está, y contornea la siguiente', async () => {
    const { frame, fixture, complete } = await render(true);
    expect(frame.classList).not.toContain('is-photo-loading');
    complete.mockReturnValue(false);
    fixture.componentInstance.src.set('https://cdn.test/b.webp');
    await fixture.whenStable();
    expect(frame.classList).toContain('is-photo-loading');
  });
});
