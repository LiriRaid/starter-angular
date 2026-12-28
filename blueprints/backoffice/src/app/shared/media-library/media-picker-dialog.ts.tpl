import { ChangeDetectionStrategy, Component, input, model, output } from '@angular/core';

import type { MediaAsset } from '@shared/media-library/media-uploader';
import { SaModal } from '@shared/components';
import { MediaGrid } from './media-grid';

/**
 * «Elegir de la biblioteca»: las imágenes del sitio ya subidas, abiertas en la carpeta del campo y con las demás a un chip de
 * distancia. Elegir una la entrega (`picked`) y cierra; no sube nada. La lista se pide al abrir, no antes.
 */
@Component({
  selector: '__PREFIX__-media-picker-dialog',
  imports: [MediaGrid, SaModal],
  template: `
    <sa-modal [(visible)]="visible" title="Elegir de la biblioteca" width="min(94vw, 52rem)" [draggable]="false" [resizable]="false">
      @if (visible()) {
        <__PREFIX__-media-grid inputId="media-picker-search" [bucket]="bucket()" [folder]="folder()" (picked)="choose($event)" />
      }
    </sa-modal>
  `,
  // Cerrado no muestra nada: tampoco ocupa sitio (ni separación) en la página.
  host: { class: 'contents' },
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class MediaPickerDialog {
  readonly visible = model(false);
  /** La carpeta con la que abre; `null` abre en todas. */
  readonly folder = input<string | null>(null);
  readonly bucket = input<MediaAsset['bucket']>('site-images');

  readonly picked = output<MediaAsset>();

  protected choose(asset: MediaAsset): void {
    this.picked.emit(asset);
    this.visible.set(false);
  }
}
