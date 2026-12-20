import { ChangeDetectionStrategy, Component, DestroyRef, inject, input, output, signal } from '@angular/core';

import { MEDIA_UPLOADER } from '@core/media/media-uploader';
import { IMAGE_TYPES, ImagePreparationError, prepareImage } from '@core/media/prepare-image';
import { safeImage } from '@core/store-design/store-design';
import { SaImageUpload, type SaImageUploadSize } from '@shared/components';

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
  private readonly uploader = inject(MEDIA_UPLOADER);

  readonly value = input('');
  readonly label = input('imagen');
  readonly size = input<SaImageUploadSize>('medium');
  readonly showImage = input(true);

  readonly valueChange = output<string>();
  /** Empezó o terminó de subir una foto. */
  readonly uploadingChange = output<boolean>();
  /** Por qué no se pudo subir; vacío al empezar otra vez. */
  readonly failed = output<string>();

  readonly uploading = signal(false);
  protected readonly accept = IMAGE_TYPES.join(',');
  private destroyed = false;

  constructor() {
    inject(DestroyRef).onDestroy(() => (this.destroyed = true));
  }

  async upload(file: File): Promise<void> {
    const before = this.value();
    this.failed.emit('');
    this.setUploading(true);
    try {
      const url = safeImage(await this.uploader.upload(await prepareImage(file)));
      if (this.destroyed || this.value() !== before) return;
      if (url) this.valueChange.emit(url);
      else this.failed.emit('El almacenamiento respondió una dirección que la tienda no acepta.');
    } catch (error) {
      if (!this.destroyed) this.failed.emit(error instanceof ImagePreparationError ? error.message : 'No se pudo subir la imagen. Inténtalo de nuevo.');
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
