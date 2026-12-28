import { Injectable, signal } from '@angular/core';

export type SkeletonHints = Readonly<Record<string, Readonly<Record<string, number>>>>;

const record = (value: unknown): value is Record<string, unknown> => typeof value === 'object' && value !== null && !Array.isArray(value);

/** Lo que el servidor contestó, quedándose solo con regiones de números. */
function parse(value: unknown): SkeletonHints {
  if (!record(value)) return {};
  return Object.fromEntries(
    Object.entries(value)
      .filter((entry): entry is [string, Record<string, unknown>] => record(entry[1]) && Object.values(entry[1]).every((number) => typeof number === 'number'))
      .map(([region, hint]) => [region, hint as Record<string, number>]),
  );
}

/**
 * Las pistas del skeleton, en memoria. Va aparte de `SkeletonRowsService` porque la sesión, que se carga al arrancar, solo
 * necesita guardarlas: armar las filas es cosa de las pantallas.
 */
@Injectable({ providedIn: 'root' })
export class SkeletonHintsStore {
  readonly hints = signal<SkeletonHints>({});
  private answered = false;

  /** El servidor ya contestó, aunque no tuviera nada para esta cuenta: no hace falta volver a preguntar. */
  known(): boolean {
    return this.answered;
  }

  set(value: unknown): void {
    this.answered = record(value);
    // Una lista que no alcanzó a contarse esta vez conserva lo que ya se sabía de ella.
    this.hints.update((known) => ({ ...known, ...parse(value) }));
  }

  /** Algo cambió en el servidor: la próxima revisión de sesión las vuelve a pedir; mientras, sirven las que hay. */
  stale(): void {
    this.answered = false;
  }

  clear(): void {
    this.answered = false;
    this.hints.set({});
  }
}
