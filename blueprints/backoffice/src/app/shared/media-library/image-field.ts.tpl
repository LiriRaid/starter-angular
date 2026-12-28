import { ChangeDetectionStrategy, Component, ElementRef, computed, inject, input, output, signal } from '@angular/core';

import type { MediaAsset } from '@shared/media-library/media-uploader';
import { isTemporaryImage, safeImage } from '@shared/utils/safe-image';
import { SaButton, SaInput, SaMediaPreview } from '@shared/components';
import { MediaPickerDialog } from './media-picker-dialog';
import { ImageTile, TEMPORARY_IMAGE_NOTICE } from './image-tile';

/**
 * Un campo de imagen: el cuadro con su miniatura, que es el botón para subir una foto, su dirección, que se puede pegar, y
 * el botón para elegir una de la biblioteca y el de quitarla. Una foto que aún no está en un almacenamiento se avisa y deja la dirección vacía, porque la suya
 * solo sirve en esta página.
 */
@Component({
  selector: '__PREFIX__-image-field',
  imports: [ImageTile, MediaPickerDialog, SaButton, SaInput, SaMediaPreview],
  templateUrl: './image-field.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ImageField {
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);

  readonly inputId = input.required<string>();
  readonly label = input.required<string>();
  readonly value = input('');
  readonly hint = input<string | undefined>(undefined);
  /** En una lista, que una foto no está guardada se dice una sola vez. */
  readonly showNotice = input(true);
  /** «Quitar» vacía la imagen; donde la fila ya se borra con su basurero, sobra. */
  readonly removable = input(true);
  /** La carpeta de `site-images` donde se guardan las fotos de este campo. */
  readonly folder = input('home');
  readonly bucket = input<MediaAsset['bucket']>('site-images');

  readonly valueChange = output<string>();
  /** Empezó o terminó de subir una foto. */
  readonly uploadingChange = output<boolean>();

  readonly uploading = signal(false);
  readonly error = signal('');
  readonly libraryOpen = signal(false);
  protected readonly viewing = signal(false);
  readonly isTemporary = computed(() => isTemporaryImage(this.value()));
  protected readonly notice = TEMPORARY_IMAGE_NOTICE;

  protected readonly filename = computed(() => {
    if (!this.value() || this.isTemporary()) return '';
    try {
      return decodeURIComponent(new URL(this.value(), 'https://local.invalid').pathname.split('/').pop() ?? '');
    } catch {
      return '';
    }
  });

  /** Una imagen de la biblioteca: se usa su dirección tal cual, sin subir nada. */
  choose(asset: MediaAsset): void {
    const url = safeImage(asset.url);
    if (url) this.write(url);
    else this.error.set('El almacenamiento respondió una dirección que la tienda no acepta.');
  }

  write(value: string): void {
    this.error.set('');
    this.valueChange.emit(value);
  }

  /** Vacía el campo; el foco pasa a la dirección, porque el botón de quitar desaparece. */
  clear(): void {
    this.write('');
    this.host.nativeElement.querySelector<HTMLInputElement>('sa-input input')?.focus();
  }

  onUploading(uploading: boolean): void {
    this.uploading.set(uploading);
    this.uploadingChange.emit(uploading);
  }
}
