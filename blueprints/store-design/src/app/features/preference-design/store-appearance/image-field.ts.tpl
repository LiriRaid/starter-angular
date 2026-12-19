import { ChangeDetectionStrategy, Component, ElementRef, computed, inject, input, output, signal } from '@angular/core';

import { isTemporaryImage } from '@core/store-design/store-design';
import { SaButton, SaInput } from '@shared/components';
import { ImageTile, TEMPORARY_IMAGE_NOTICE } from './image-tile';

/**
 * Un campo de imagen: el cuadro con su miniatura, que es el botón para subir una foto, su dirección, que se puede pegar, y
 * el botón para quitarla. Una foto que aún no está en un almacenamiento se avisa y deja la dirección vacía, porque la suya
 * solo sirve en esta página.
 */
@Component({
  selector: '__PREFIX__-image-field',
  imports: [ImageTile, SaButton, SaInput],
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

  readonly valueChange = output<string>();
  /** Empezó o terminó de subir una foto. */
  readonly uploadingChange = output<boolean>();

  readonly uploading = signal(false);
  readonly error = signal('');
  readonly libraryNotice = signal(false);
  readonly isTemporary = computed(() => isTemporaryImage(this.value()));
  protected readonly notice = TEMPORARY_IMAGE_NOTICE;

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
