import { Directive, ElementRef, DestroyRef, afterNextRender, effect, inject, input, signal, untracked } from '@angular/core';

/** De dónde llega una sección en cada animación; termina en su sitio, visible y a su tamaño. */
const FROM: Readonly<Record<string, Readonly<Record<string, number>>>> = {
  fade: { autoAlpha: 0 },
  up: { autoAlpha: 0, y: 24 },
  zoom: { autoAlpha: 0, scale: 0.97 },
};
/** Solo lo que GSAP escribe: la sección guarda en `style` sus colores y tamaños. */
const WRITTEN = 'opacity,visibility,transform';

/**
 * Anima una sección de la tienda al llegar a ella. Solo en el navegador y solo si todavía no se ve: lo que ya está a la
 * vista no parpadea. En la vista previa, cambiar la animación la repite. Con «reducir movimiento» no hace nada.
 */
@Directive({ selector: '[appStoreAnimate]' })
export class StoreAnimate {
  readonly appStoreAnimate = input('none');
  readonly preview = input(false);

  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);
  private readonly ready = signal(false);
  private cleanup: (() => void) | null = null;
  private run = 0;
  private started = false;

  constructor() {
    afterNextRender(() => this.ready.set(true));
    effect(() => {
      if (!this.ready()) return;
      const animation = this.appStoreAnimate();
      untracked(() => void this.start(animation));
    });
    inject(DestroyRef).onDestroy(() => {
      this.run++;
      this.cleanup?.();
    });
  }

  private async start(animation: string): Promise<void> {
    this.cleanup?.();
    this.cleanup = null;
    const run = ++this.run;
    const replay = this.started && this.preview();
    this.started = true;

    const element = this.host.nativeElement;
    const view = element.ownerDocument.defaultView;
    const from = FROM[animation];
    if (!from || !view || typeof view.IntersectionObserver === 'undefined' || view.matchMedia?.('(prefers-reduced-motion: reduce)').matches) return;
    if (!replay && element.getBoundingClientRect().top < view.innerHeight) return;

    const { gsap } = await import('gsap');
    if (run !== this.run) return;
    const reveal = () => gsap.to(element, { autoAlpha: 1, y: 0, scale: 1, duration: 0.85, ease: 'power3.out', clearProps: WRITTEN });
    gsap.set(element, from);
    let observer: IntersectionObserver | null = null;
    if (replay) reveal();
    else {
      observer = new view.IntersectionObserver(
        (entries) => {
          if (!entries.some((entry) => entry.isIntersecting)) return;
          observer?.disconnect();
          reveal();
        },
        // Basta con que asome (un poco por encima del borde de abajo): una sección más alta que varias pantallas nunca llega a verse en proporción.
        { rootMargin: '0px 0px -8% 0px' },
      );
      observer.observe(element);
    }
    this.cleanup = () => {
      observer?.disconnect();
      gsap.killTweensOf(element);
      gsap.set(element, { clearProps: WRITTEN });
    };
  }
}
