import { Directive, inject, input, output } from '@angular/core';

import { itemFramingKey, type ImageFocus, type StoreSection } from '@shared/store-design/store-design';
import { STORE_IMAGE } from './store-image';

/**
 * Lo que comparten las secciones con fotos que se encuadran: qué sección dibujan, si se miran en la vista previa y en qué
 * aparato, el encuadre que se mueve en ella y el tamaño al que se pide cada foto.
 */
@Directive()
export abstract class StoreFramedSection {
  protected readonly sized = inject(STORE_IMAGE);
  protected readonly frameKey = itemFramingKey;
  readonly section = input.required<StoreSection>();
  readonly preview = input(false);
  readonly device = input<'desktop' | 'mobile'>('desktop');
  readonly framingChange = output<{ readonly image: string; readonly focus: ImageFocus }>();
}
