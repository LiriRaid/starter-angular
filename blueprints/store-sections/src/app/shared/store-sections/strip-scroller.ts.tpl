import { DestroyRef, Directive, ElementRef, afterNextRender, inject, signal } from '@angular/core';

/** El movimiento de una fila que se recorre de lado con dos flechas: cuánto avanza y si ya llegó a un extremo. */
@Directive({
  selector: '[saStripScroller]',
  exportAs: 'saStripScroller',
  host: { '(scroll)': 'measure()' },
})
export class StripScroller {
  private readonly strip = inject<ElementRef<HTMLElement>>(ElementRef).nativeElement;

  readonly atStart = signal(true);
  readonly atEnd = signal(true);

  constructor() {
    const destroyRef = inject(DestroyRef);
    afterNextRender(() => {
      this.measure();
      if (typeof ResizeObserver === 'undefined') return;
      const observer = new ResizeObserver(() => this.measure());
      observer.observe(this.strip);
      destroyRef.onDestroy(() => observer.disconnect());
    });
  }

  measure(): void {
    const { scrollLeft, clientWidth, scrollWidth } = this.strip;
    this.atStart.set(scrollLeft <= 1);
    this.atEnd.set(scrollLeft + clientWidth >= scrollWidth - 1);
  }

  /** Avanza casi una pantalla de la fila, para que el último que se veía siga a la vista. */
  move(direction: -1 | 1): void {
    const reducedMotion = globalThis.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
    this.strip.scrollBy({
      left: direction * this.strip.clientWidth * 0.8,
      behavior: reducedMotion ? 'auto' : 'smooth',
    });
  }
}
