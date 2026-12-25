import { ChangeDetectionStrategy, Component, computed, inject } from '@angular/core';

import { MediaDecisionService } from '@shared/media-library/media-decision.service';
import { SaButton, SaModal } from '@shared/components';

/**
 * La ventana que sale al subir una imagen que ya existe. Los mismos bytes: «Esta imagen ya está en la biblioteca», con usar la que
 * hay o cancelar. El mismo nombre con otros bytes: «Ya existe una imagen llamada …», con reemplazarla o cancelar. Se pone una
 * sola vez en la página; `MediaDecisionService` le da la pregunta.
 */
@Component({
  selector: '__PREFIX__-media-decision-dialog',
  imports: [SaButton, SaModal],
  templateUrl: './media-decision-dialog.html',
  // Cerrado no muestra nada: tampoco ocupa sitio (ni separación) en la página.
  host: { class: 'contents' },
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class MediaDecisionDialog {
  private readonly decisions = inject(MediaDecisionService);

  protected readonly request = computed(() => this.decisions.pending()?.request ?? null);
  protected readonly replacing = computed(() => this.request()?.kind === 'name_conflict');

  protected answer(accepted: boolean): void {
    this.decisions.answer(accepted);
  }
}
