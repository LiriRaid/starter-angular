import { ChangeDetectionStrategy, Component, ElementRef, afterRenderEffect, computed, input, viewChildren } from '@angular/core';

export interface SaDonutSegment {
  readonly value: number;
  readonly color: string;
}

/** Cuánto tarda en ir de un reparto a otro, y cuántas posturas intermedias se calculan: entre una y otra el navegador interpola solo. */
const GROW_MS = 700;
const GROW_STEPS = 28;
/** Sale rápido y frena al final, como las barras (`cubic-bezier(0.33, 1, 0.68, 1)`). */
const ease = (time: number): number => 1 - (1 - time) ** 3;

type Side = 'right' | 'left';

/** Cómo queda una mitad de un arco que va de 0 a `end` grados: la derecha muestra hasta 180 y la izquierda lo que pasa de ahí. */
export function halfPose(side: Side, end: number): { transform: string; opacity: number } {
  const turn = side === 'right' ? Math.min(end, 180) - 180 : Math.max(end, 180) - 360;
  return { transform: `rotate(${turn}deg)`, opacity: turn > -180 ? 1 : 0 };
}

/**
 * Dona: un anillo con un tramo por valor, y lo del centro adentro. Al aparecer o cambiar de valores, los tramos crecen
 * girando piezas ya pintadas (`transform`), que mueve la tarjeta gráfica. Cada tramo es un arco desde arriba hasta donde
 * termina, y los de más adelante van debajo: así entre dos tramos nunca se abre una rendija.
 */
@Component({
  selector: 'sa-donut',
  template: `
    <span class="donut-track" aria-hidden="true"></span>
    @for (segment of segments(); track $index) {
      <span #arc class="donut-arc" aria-hidden="true" [style.--donut-color]="segment.color" [style.z-index]="segments().length - $index">
        <span class="donut-half is-right"><span class="donut-turn"></span></span>
        <span class="donut-half is-left"><span class="donut-turn"></span></span>
      </span>
    }
    <div class="donut-center"><ng-content /></div>
  `,
  styleUrl: './sa-donut.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SaDonut {
  readonly segments = input.required<readonly SaDonutSegment[]>();

  private readonly arcs = viewChildren<ElementRef<HTMLElement>>('arc');
  /** Dónde termina cada tramo, en grados desde arriba; uno sin valor no dibuja arco. */
  private readonly ends = computed(() => {
    const total = this.segments().reduce((sum, segment) => sum + segment.value, 0);
    let sum = 0;
    return this.segments().map((segment) => (segment.value > 0 ? ((sum += segment.value) / total) * 360 : 0));
  });
  private from: readonly number[] = [];
  private to: readonly number[] = [];
  private startedAt = 0;

  constructor() {
    afterRenderEffect(() => this.turnTo(this.ends(), this.arcs()));
  }

  private turnTo(ends: readonly number[], arcs: readonly ElementRef<HTMLElement>[]): void {
    if (ends.length === this.to.length && ends.every((end, index) => end === this.to[index])) return;
    // A mitad de un cambio se sigue desde donde va, no desde el reparto anterior.
    const progress = ease(Math.min(1, (performance.now() - this.startedAt) / GROW_MS));
    const current = this.to.map((end, index) => this.from[index] + (end - this.from[index]) * progress);
    // Un tramo que no existía nace donde terminaba el último.
    this.from = ends.map((_, index) => current[index] ?? current.at(-1) ?? 0);
    this.to = ends;
    this.startedAt = performance.now();
    const still = typeof matchMedia !== 'undefined' && matchMedia('(prefers-reduced-motion: reduce)').matches;
    arcs.forEach(({ nativeElement: arc }, index) => {
      for (const side of ['right', 'left'] as const) {
        const half = arc.querySelector<HTMLElement>(`.donut-half.is-${side} .donut-turn`);
        if (!half) continue;
        Object.assign(half.style, halfPose(side, this.to[index]));
        if (still || typeof half.animate !== 'function') continue;
        half.getAnimations().forEach((animation) => animation.cancel());
        half.animate(
          Array.from({ length: GROW_STEPS + 1 }, (_, step) => halfPose(side, this.from[index] + (this.to[index] - this.from[index]) * ease(step / GROW_STEPS))),
          { duration: GROW_MS, easing: 'linear' },
        );
      }
    });
  }
}
