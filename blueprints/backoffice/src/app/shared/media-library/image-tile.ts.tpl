import { ChangeDetectionStrategy, Component, DestroyRef, inject, input, output, signal } from '@angular/core';

import { MediaDecisionService } from '@shared/media-library/media-decision.service';
import { MEDIA_UPLOADER, type MediaAsset } from '@shared/media-library/media-uploader';
import { IMAGE_TYPES, ImagePreparationError, prepareImage } from '@shared/media-library/prepare-image';
import { safeImage } from '@shared/utils/safe-image';
import { SaImageUpload, type SaImageUploadSize } from '@shared/components';
import { AlertService } from '@shared/services/alert.service';

/** Lo que se dice junto a una foto que aún no está en un almacenamiento. */
export const TEMPORARY_IMAGE_NOTICE = 'La foto se ve aquí hasta que recargues la página. Para guardarla hay que conectar un almacenamiento.';

/**
 * El cuadro de una imagen de la tienda: su miniatura, que es también el botón para subir otra, o solo el botón cuando la
 * miniatura ya se ve al lado (`showImage` en `false`). La foto se reduce antes de subirla y `valueChange` da la dirección que responde `MEDIA_UPLOADER`. Si mientras sube la imagen cambia por otro lado, o
 * el cuadro desaparece, la foto se descarta.
 */
@Component({
  selector: '__PREFIX__-image-tile',
  imports: [SaImageUpload],
  template: `<sa-image-upload [imageUrl]="showImage() ? value() : null" [label]="label()" [size]="size()" [accept]="accept" [loading]="uploading()" (fileSelected)="upload($event)" />`,
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { class: 'flex shrink-0' },
})
export class ImageTile {
  private readonly alerts = inject(AlertService);
  private readonly uploader = inject(MEDIA_UPLOADER);
  private readonly decisions = inject(MediaDecisionService);

  readonly value = input('');
  readonly label = input('imagen');
  readonly size = input<SaImageUploadSize>('medium');
  readonly showImage = input(true);
  /** La carpeta de `site-images` donde se guarda la foto. */
  readonly folder = input('home');
  /** El almacenamiento: las fotos de producto van a `product-images`, en la carpeta de su categoría. */
  readonly bucket = input<MediaAsset['bucket']>('site-images');

  readonly valueChange = output<string>();
  /** Empezó o terminó de subir una foto. */
  readonly uploadingChange = output<boolean>();
  /** Por qué no se pudo subir; vacío al empezar otra vez. */
  readonly failed = output<string>();

  readonly uploading = signal(false);
  protected readonly accept = IMAGE_TYPES.join(',');
  private destroyed = false;
  /** Hay una pregunta abierta hecha por este cuadro. */
  private asking = false;

  constructor() {
    inject(DestroyRef).onDestroy(() => {
      this.destroyed = true;
      // Si el cuadro desaparece con la pregunta abierta, se cancela: nadie queda esperando una respuesta.
      if (this.asking) this.decisions.answer(false);
    });
  }

  async upload(file: File): Promise<void> {
    const before = this.value();
    this.failed.emit('');
    this.setUploading(true);
    try {
      const prepared = await prepareImage(file);
      const photo = new File([prepared], file.name, { type: prepared.type });
      const target = { folder: this.folder(), bucket: this.bucket() };
      let result = await this.uploader.upload(photo, target);
      if (result.status === 'exists' || result.status === 'name_conflict') {
        // Esa imagen ya está: se pregunta antes de usar la que hay o de reemplazarla, y cancelar no cambia nada.
        this.asking = true;
        const accepted = await this.decisions.ask({ kind: result.status, asset: result.asset }).finally(() => (this.asking = false));
        if (!accepted) return;
        if (result.status === 'name_conflict') result = await this.uploader.upload(photo, target, { replace: true });
      }
      if (result.status === 'name_conflict') {
        // Otra persona se quedó con el nombre entre la pregunta y el reemplazo: no se escribe nada y se dice por qué.
        if (!this.destroyed) this.failed.emit('Otra persona acaba de subir una imagen con ese nombre. Inténtalo de nuevo.');
        return;
      }
      const url = safeImage(result.asset.url);
      if (this.destroyed || this.value() !== before) return;
      if (url) {
        this.valueChange.emit(url);
        this.alerts.showSuccess('Imagen lista', file.name);
      } else {
        const rejected = 'El almacenamiento respondió una dirección que la tienda no acepta.';
        this.failed.emit(rejected);
        this.alerts.showError('No se subió la imagen', rejected);
      }
    } catch (error) {
      if (this.destroyed) return;
      const reason = error instanceof ImagePreparationError ? error.message : 'No se pudo subir la imagen. Inténtalo de nuevo.';
      this.failed.emit(reason);
      this.alerts.showError('No se subió la imagen', reason);
    } finally {
      this.setUploading(false);
    }
  }

  private setUploading(uploading: boolean): void {
    if (this.destroyed) return;
    this.uploading.set(uploading);
    this.uploadingChange.emit(uploading);
  }
}
