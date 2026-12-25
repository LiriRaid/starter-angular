import {
  ChangeDetectionStrategy,
  Component,
  ElementRef,
  ViewEncapsulation,
  booleanAttribute,
  computed,
  input,
  output,
  viewChild,
} from '@angular/core';

import { SaIcon } from '../sa-icon/sa-icon';

export type SaImageUploadSize = 'small' | 'medium' | 'large';

const ICON_SIZES: Readonly<Record<SaImageUploadSize, string>> = {
  small: '14',
  medium: '18',
  large: '28',
};

/**
 * Un cuadro que es a la vez la miniatura de una imagen y el botón para subirla o cambiarla. La flecha de subir se ve siempre,
 * también sobre la imagen, para que se entienda en una pantalla táctil. Solo elige el archivo: validarlo, subirlo y guardar su
 * dirección es de quien lo usa, que mientras tanto pone `loading`. Para abrir la imagen en grande está `sa-preview`.
 */
@Component({
  selector: 'sa-image-upload',
  imports: [SaIcon],
  templateUrl: './sa-image-upload.html',
  styleUrl: './sa-image-upload.css',
  encapsulation: ViewEncapsulation.None,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SaImageUpload {
  readonly imageUrl = input<string | null>(null);
  /** Qué imagen es, en minúscula: completa el nombre del botón («Subir logo», «Cambiar logo»). */
  readonly label = input('imagen');
  readonly size = input<SaImageUploadSize>('medium');
  /** Los formatos que se pueden elegir, como en un `input` de archivo. */
  readonly accept = input('image/*');
  readonly loading = input(false, { transform: booleanAttribute });
  readonly disabled = input(false, { transform: booleanAttribute });

  readonly fileSelected = output<File>();

  readonly name = computed(() => `${this.imageUrl() ? 'Cambiar' : 'Subir'} ${this.label()}`);
  readonly iconSize = computed(() => ICON_SIZES[this.size()]);
  private readonly fileInput = viewChild.required<ElementRef<HTMLInputElement>>('fileInput');

  /** Mientras sube no elige nada, pero el botón no se apaga: perdería el foco de quien usa el teclado. */
  choose(): void {
    if (this.loading()) return;
    this.fileInput().nativeElement.click();
  }

  /** Vacía el campo después de leerlo: elegir otra vez el mismo archivo también avisa. */
  onFileInputChange(event: Event): void {
    const input = event.target as HTMLInputElement;
    const file = input.files?.[0];
    input.value = '';
    if (file) this.fileSelected.emit(file);
  }
}
