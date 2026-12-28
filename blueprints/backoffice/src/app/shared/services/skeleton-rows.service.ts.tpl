import { Injectable, inject } from '@angular/core';

import { hintsOf, pendingFrom } from '@shared/utils/skeleton-rows';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';

/** De dónde salen las filas que dibuja el skeleton de una lista: de lo que el API informó de esa región al entrar. */
@Injectable({ providedIn: 'root' })
export class SkeletonRowsService {
  private readonly store = inject(SkeletonHintsStore);

  /** Las filas de `list` mientras carga (ver `pendingFrom`). Se lee dentro de un `computed`: si llega la pista se rearman. */
  pending<T extends object>(region: string, list: string, sample: T, fallback: number): (T & { readonly id: string })[] {
    const hint = this.store.hints()[region];
    return pendingFrom((key) => hint?.[key] ?? null, list, sample, fallback);
  }

  /** Cuántas filas anunció el API de esa lista; `null` si no dijo nada. Con 0 se muestra ya el vacío. */
  count(region: string, list: string): number | null {
    const known = this.store.hints()[region]?.[list];
    return typeof known === 'number' ? known : null;
  }

  /** Las cifras de los indicadores de una pantalla, tal como las anunció el API (o las de `sample`). */
  figures<T extends object>(region: string, sample: T): T {
    return this.pending(region, 'summary', sample, 1)[0] ?? sample;
  }

  /** Pone al día la región con lo que la pantalla acaba de cargar, ya reducido a los campos que se ven. */
  learn(region: string, lists: Readonly<Record<string, readonly object[]>>): void {
    const names = Object.keys(lists);
    const others = Object.entries(this.store.hints()[region] ?? {}).filter(([key]) => !names.includes(key.split(':')[0]));
    this.store.hints.update((all) => ({ ...all, [region]: Object.assign(Object.fromEntries(others), ...names.map((list) => hintsOf(list, lists[list]))) }));
  }
}
