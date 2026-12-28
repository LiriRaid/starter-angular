import { gsap } from 'gsap';

import { LoginScene } from './login-scene';

describe('LoginScene', () => {
  const contexts = HTMLCanvasElement.prototype.getContext;
  let context: Record<string, ReturnType<typeof vi.fn> | unknown>;
  let begin: () => void;
  let tick: (time: number) => void;

  const reducedMotion = (reduced: boolean): void => {
    vi.stubGlobal('matchMedia', (query: string) => ({ matches: reduced && query.includes('reduce'), media: query, addEventListener: () => {}, removeEventListener: () => {} }));
  };

  const mount = () => {
    const root = document.createElement('div');
    root.innerHTML = '<div><i data-login-orb></i></div><div class="backdrop"><canvas></canvas></div>';
    Object.defineProperty(root.querySelector('.backdrop'), 'clientWidth', { value: 800 });
    Object.defineProperty(root.querySelector('.backdrop'), 'clientHeight', { value: 600 });
    const scene = new LoginScene();
    scene.start(root, root.querySelector('canvas')!);
    return { root, scene };
  };

  beforeEach(() => {
    context = { setTransform: vi.fn(), clearRect: vi.fn(), stroke: vi.fn(), drawImage: vi.fn(), fillRect: vi.fn(), beginPath: vi.fn(), arc: vi.fn(), fill: vi.fn(), createRadialGradient: vi.fn(() => ({ addColorStop: vi.fn() })) };
    HTMLCanvasElement.prototype.getContext = (() => context) as unknown as typeof contexts;
    vi.stubGlobal(
      'Path2D',
      class {
        moveTo(): void {}
        lineTo(): void {}
      },
    );
    begin = () => {};
    tick = () => {};
    vi.spyOn(gsap, 'delayedCall').mockImplementation(((_delay: number, callback: () => void) => {
      begin = callback;
      return { kill: () => {} };
    }) as unknown as typeof gsap.delayedCall);
    vi.spyOn(gsap.ticker, 'add').mockImplementation(((callback: (time: number) => void) => {
      tick = callback;
      return callback;
    }) as unknown as typeof gsap.ticker.add);
  });

  afterEach(() => {
    HTMLCanvasElement.prototype.getContext = contexts;
    vi.restoreAllMocks();
    vi.unstubAllGlobals();
  });

  it('espera a la entrada antes de pintar nada', () => {
    reducedMotion(false);
    const { root, scene } = mount();
    expect(context['setTransform']).not.toHaveBeenCalled();
    expect(root.classList.contains('is-scene-ready')).toBe(false);
    begin();
    expect(context['setTransform']).toHaveBeenCalled();
    expect(root.classList.contains('is-scene-ready')).toBe(true);
    scene.stop();
  });

  it('pinta como mucho treinta fotogramas por segundo, sea cual sea la frecuencia de la pantalla', () => {
    reducedMotion(false);
    const { scene } = mount();
    begin();
    for (let frame = 1; frame <= 120; frame++) tick(frame / 120);
    const painted = (context['clearRect'] as ReturnType<typeof vi.fn>).mock.calls.length;
    expect(painted).toBeGreaterThanOrEqual(29);
    expect(painted).toBeLessThanOrEqual(31);
    scene.stop();
  });

  it('copia un punto ya pintado por cada partícula en lugar de pintar un degradado para cada una', () => {
    reducedMotion(false);
    const { scene } = mount();
    begin();
    tick(1);
    expect((context['drawImage'] as ReturnType<typeof vi.fn>).mock.calls.length).toBeGreaterThanOrEqual(28);
    expect(context['createRadialGradient']).toHaveBeenCalledTimes(1);
    scene.stop();
  });

  it('mueve los brillos solo con los fotogramas del lienzo, para no recomponer la página en cada refresco', () => {
    reducedMotion(false);
    const { root, scene } = mount();
    const orb = root.querySelector<HTMLElement>('[data-login-orb]')!;
    begin();
    expect(orb.style.transform).toBe('');
    tick(1);
    expect(orb.style.transform).toContain('translate3d(');
    scene.stop();
  });

  it('no arranca cuando la persona pidió menos movimiento', () => {
    reducedMotion(true);
    const { root, scene } = mount();
    expect(gsap.delayedCall).not.toHaveBeenCalled();
    expect(root.classList.contains('is-scene-ready')).toBe(false);
    scene.stop();
  });
});
