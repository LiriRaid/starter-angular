import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import { sampleImage, type SectionItem, type StoreSection } from '@core/store-design/store-design';
import { SaCarousel, SaIcon } from '@shared/components';

/** Un producto de muestra: la vista previa no tiene catálogo, así que dibuja tarjetas de ejemplo con la cantidad pedida. */
interface SampleProduct {
  readonly name: string;
  readonly price: string;
  readonly image: string;
}

const SAMPLE_NAMES = ['Bolso de cuero', 'Cinturón trenzado', 'Cartera mini', 'Libreta A5', 'Llavero', 'Mochila', 'Tarjetero', 'Agenda'];

/**
 * La portada de la tienda dibujada con el borrador, dentro del backoffice. Es una aproximación de la tienda: la tienda
 * real dibuja las mismas secciones con sus propios componentes, a partir del mismo documento.
 */
@Component({
  selector: '__PREFIX__-store-preview',
  imports: [SaCarousel, SaIcon],
  templateUrl: './store-preview.html',
  styleUrl: './store-preview.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StorePreview {
  readonly sections = input.required<readonly StoreSection[]>();
  readonly mobile = input(false);

  readonly visible = computed(() => this.sections().filter((section) => section.visible));

  /** Las imágenes de las diapositivas, la misma lista mientras las diapositivas no cambian (el carrusel compara por referencia). */
  private readonly slideImages = new WeakMap<readonly SectionItem[], string[]>();

  text(section: StoreSection, key: string): string {
    const value = section.settings[key];
    return typeof value === 'string' || typeof value === 'number' ? String(value) : '';
  }

  paragraphs(section: StoreSection, key: string): string[] {
    return this.text(section, key)
      .split('\n')
      .filter((line) => line.trim());
  }

  items(section: StoreSection, key: string): readonly SectionItem[] {
    const value = section.settings[key];
    return Array.isArray(value) ? value : [];
  }

  images(section: StoreSection): string[] {
    const slides = this.items(section, 'slides');
    let images = this.slideImages.get(slides);
    if (!images) {
      images = slides.map((slide) => slide['imageUrl'] ?? '').filter(Boolean);
      this.slideImages.set(slides, images);
    }
    return images;
  }

  intervalMs(section: StoreSection): number {
    return (Number(section.settings['interval']) || 5) * 1000;
  }

  products(section: StoreSection): SampleProduct[] {
    const limit = Number(section.settings['limit']) || 0;
    return Array.from({ length: limit }, (_, index) => ({
      name: SAMPLE_NAMES[index % SAMPLE_NAMES.length] ?? 'Producto',
      price: `$${(19 + index * 7).toFixed(2)}`,
      image: sampleImage(30 + index * 40, ''),
    }));
  }

  columns(section: StoreSection): number {
    return this.mobile() ? 2 : Number(section.settings['columns']) || 3;
  }
}
