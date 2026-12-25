import { Injectable, signal } from '@angular/core';

import type { MediaAsset } from './media-uploader';

/** Lo que hay que preguntar: los mismos bytes ya están (`exists`), o el nombre ya lo tiene otra imagen (`name_conflict`). */
export interface MediaDecision {
  readonly kind: 'exists' | 'name_conflict';
  /** La imagen que ya estaba. */
  readonly asset: MediaAsset;
}

/**
 * La pregunta abierta al subir una imagen que ya existe. Una sola a la vez: la ventana (`MediaDecisionDialog`) la muestra y
 * `answer` la cierra. `true` es aceptar (usar la existente, o reemplazar) y `false`, cancelar.
 */
@Injectable({ providedIn: 'root' })
export class MediaDecisionService {
  readonly pending = signal<{ readonly request: MediaDecision; readonly resolve: (accepted: boolean) => void } | null>(null);

  ask(request: MediaDecision): Promise<boolean> {
    this.pending()?.resolve(false);
    return new Promise((resolve) => this.pending.set({ request, resolve }));
  }

  answer(accepted: boolean): void {
    const open = this.pending();
    if (!open) return;
    this.pending.set(null);
    open.resolve(accepted);
  }
}
