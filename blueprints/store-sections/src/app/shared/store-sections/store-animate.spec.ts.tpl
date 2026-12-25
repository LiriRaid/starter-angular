import { Component, signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { StoreAnimate } from './store-animate';

@Component({
  imports: [StoreAnimate],
  template: `<section [appStoreAnimate]="animation()" style="--store-bg: red">Hola</section>`,
})
class Host {
  readonly animation = signal('up');
}

describe('StoreAnimate', () => {
  let reveal: (() => void) | undefined;
  let observed: IntersectionObserverInit | undefined;
  let below = 5000;

  beforeEach(() => {
    reveal = undefined;
    below = 5000;
    vi.stubGlobal(
      'IntersectionObserver',
      class {
        constructor(private readonly callback: (entries: { isIntersecting: boolean }[]) => void, options?: IntersectionObserverInit) {
          observed = options;
        }
        observe(): void {
          reveal = () => this.callback([{ isIntersecting: true }]);
        }
        disconnect(): void {}
      },
    );
    vi.spyOn(HTMLElement.prototype, 'getBoundingClientRect').mockImplementation(() => ({ top: below }) as DOMRect);
  });
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  const render = async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    return fixture.nativeElement.querySelector('section') as HTMLElement;
  };

  it('hides a section out of view until the visitor reaches it, keeping its own style', async () => {
    const section = await render();
    await vi.waitFor(() => expect(section.style.visibility).toBe('hidden'));
    reveal!();
    // Los frames no se esperan (en el CI no llegan a tiempo): la animación que arrancó se lleva a su final.
    const { gsap } = await import('gsap');
    const tweens = gsap.getTweensOf(section);
    expect(tweens).toHaveLength(1);
    tweens[0]!.progress(1);
    expect(section.style.visibility).not.toBe('hidden');
    expect(section.style.transform).toBe('');
    expect(section.style.getPropertyValue('--store-bg')).toBe('red');
  });

  it('shows a section as soon as its first part enters, however tall it is', async () => {
    const section = await render();
    await vi.waitFor(() => expect(section.style.visibility).toBe('hidden'));
    expect(observed?.threshold ?? 0).toBe(0);
  });

  it('leaves alone what is already in view', async () => {
    below = 10;
    const section = await render();
    await new Promise((resolve) => setTimeout(resolve, 50));
    expect(section.style.opacity).toBe('');
    expect(reveal).toBeUndefined();
  });

  it('does nothing when the visitor asks for less motion', async () => {
    vi.stubGlobal('matchMedia', () => ({ matches: true }));
    const section = await render();
    await new Promise((resolve) => setTimeout(resolve, 50));
    expect(section.style.opacity).toBe('');
  });
});
