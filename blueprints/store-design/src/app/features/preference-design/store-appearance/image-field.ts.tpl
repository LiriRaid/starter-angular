import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, inject, input, output, signal, viewChild } from '@angular/core';

import { MEDIA_UPLOADER } from '@core/media/media-uploader';
import { IMAGE_TYPES, ImagePreparationError, prepareImage } from '@core/media/prepare-image';
import { safeImage } from '@core/store-design/store-design';
import { SaButton, SaIcon, SaInput } from '@shared/components';

/**
 * Un campo de imagen: su miniatura, su dirección, que se puede pegar, y los botones para subir una foto y para quitarla.
 * La foto se reduce antes de subirla y el campo guarda la dirección que responde `MEDIA_UPLOADER`; sin uno conectado, el
 * botón queda apagado y el campo lo avisa. Si el campo desaparece mientras sube, la foto se descarta.
 */
@Component({
  selector: '__PREFIX__-image-field',
  imports: [SaButton, SaIcon, SaInput],
  templateUrl: './image-field.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ImageField {
  private readonly uploader = inject(MEDIA_UPLOADER);
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);

  readonly inputId = input.required<string>();
  readonly label = input.required<string>();
  readonly value = input('');
  readonly hint = input<string | undefined>(undefined);
  /** En una lista, el aviso de que no hay dónde subir se dice una sola vez. */
  readonly showNotice = input(true);

  readonly valueChange = output<string>();
  /** Empezó o terminó de subir una foto. */
  readonly uploadingChange = output<boolean>();

  readonly canUpload = this.uploader !== null;
  readonly uploading = signal(false);
  readonly error = signal('');
  protected readonly accept = IMAGE_TYPES.join(',');
  private readonly fileInput = viewChild.required<ElementRef<HTMLInputElement>>('fileInput');
  private destroyed = false;
  /** Cambia con cada escritura: una foto que termina de subir no reemplaza lo que se escribió mientras tanto. */
  private writes = 0;

  constructor() {
    inject(DestroyRef).onDestroy(() => (this.destroyed = true));
  }

  choose(): void {
    this.fileInput().nativeElement.click();
  }

  write(value: string): void {
    this.writes++;
    this.error.set('');
    this.valueChange.emit(value);
  }

  /** Vacía el campo; el foco pasa a la dirección, porque el botón de quitar desaparece. */
  clear(): void {
    this.write('');
    this.host.nativeElement.querySelector<HTMLInputElement>('sa-input input')?.focus();
  }

  async onFile(event: Event): Promise<void> {
    const input = event.target as HTMLInputElement;
    const file = input.files?.[0];
    input.value = '';
    if (!file || !this.uploader) return;

    this.error.set('');
    this.setUploading(true);
    const writes = this.writes;
    try {
      const url = safeImage(await this.uploader.upload(await prepareImage(file)));
      if (this.destroyed || writes !== this.writes) return;
      if (url) this.valueChange.emit(url);
      else this.error.set('El almacenamiento respondió una dirección que la tienda no acepta.');
    } catch (error) {
      this.error.set(error instanceof ImagePreparationError ? error.message : 'No se pudo subir la imagen. Inténtalo de nuevo.');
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
