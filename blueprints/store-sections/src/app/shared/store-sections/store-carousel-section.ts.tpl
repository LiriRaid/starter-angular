import { ChangeDetectionStrategy, Component, computed } from '@angular/core';

import { itemFramingKey } from '@shared/store-design/store-design';
import { SaCarousel } from '@shared/components';
import { settingItems, settingNumber, settingText } from './section-content';
import { StoreFramedSection } from './store-framed-section';

/** Un carrusel de diapositivas, con el texto de la primera encima de la imagen. */
@Component({
  selector: '__PREFIX__-store-carousel-section',
  imports: [SaCarousel],
  template: `
    <div class="store-carousel" [attr.data-height]="text('height')" [attr.data-narrow]="hasNarrow() ? '' : null">
      <sa-carousel
        [images]="shownImages()"
        [narrowImages]="shownNarrowImages()"
        [fullscreenCover]="true"
        [framingEnabled]="preview()"
        [imageFocusY]="focusY()"
        [imageFocusX]="focusX()"
        (imageFocusChange)="setFocus($event)"
        [autoPlay]="section().settings['autoplay'] === true"
        [autoPlayDuration]="intervalMs()"
      />
      @if (slides()[0]; as slide) {
        <div class="store-carousel-overlay">
          @if (slide['heading']) {
            <h2 class="store-heading text-caption-2-regular">{{ slide['heading'] }}</h2>
          }
          @if (slide['body']) {
            <p class="store-body">{{ slide['body'] }}</p>
          }
        </div>
      }
    </div>
  `,
  styles: `
    /* La altura sale del ancho: la foto se recorta igual en la vista previa y en cualquier pantalla. */
    .store-carousel {
      position: relative;
      --carousel-aspect: 10 / 3;
      --store-carousel-max: none;
    }

    .store-carousel[data-height='small'] {
      --carousel-aspect: 5 / 1;
    }

    .store-carousel[data-height='large'] {
      --carousel-aspect: 5 / 2;
    }

    @container store-section (width < 36rem) {
      .store-carousel,
      .store-carousel[data-height] {
        --carousel-aspect: 4 / 3;
      }

      .store-carousel[data-narrow][data-height] {
        --carousel-aspect: 4 / 5;
      }

      .store-carousel-overlay {
        padding: 1rem 1rem 1.25rem;
      }
    }

    /* El texto de la primera diapositiva, encima de la imagen y sin tapar los controles del carrusel. */
    .store-carousel-overlay {
      position: absolute;
      inset: auto 0 0;
      z-index: 46;
      display: flex;
      flex-direction: column;
      gap: 0.25rem;
      padding: 1.5rem 1.5rem 2rem;
      border-radius: 0 0 1rem 1rem;
      color: var(--store-chosen-text, #fff);
      background: linear-gradient(transparent, rgb(0 0 0 / 0.55));
      pointer-events: none;
    }

    .store-carousel-overlay .store-body {
      color: color-mix(in srgb, var(--store-chosen-text, #fff) 85%, transparent);
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreCarouselSection extends StoreFramedSection {
  protected readonly slides = computed(() => settingItems(this.section(), 'slides'));
  /** La misma lista mientras las diapositivas no cambian: el carrusel compara por referencia. */
  protected readonly visibleSlides = computed(() =>
    this.slides().filter((slide) => !!slide['imageUrl']),
  );
  protected readonly images = computed(
    () => this.visibleSlides().map((slide) => slide['imageUrl'] ?? ''),
    {
      equal: (left, right) =>
        left.length === right.length && left.every((image, index) => image === right[index]),
    },
  );
  protected readonly narrowImages = computed(() => this.visibleSlides().map((slide) => slide['mobileImageUrl'] ?? ''));
  /** Al tamaño en que se ven: el carrusel a lo ancho en una computadora y la del teléfono. */
  protected readonly shownImages = computed(() => this.images().map((url) => this.sized(url, 1920)));
  protected readonly shownNarrowImages = computed(() => this.narrowImages().map((url) => (url ? this.sized(url, 828) : '')));
  protected readonly hasNarrow = computed(() => this.narrowImages().some((image) => !!image));
  private readonly focus = computed(() =>
    this.visibleSlides().map((slide) => this.section().framing?.[itemFramingKey('slides', slide, 'imageUrl')]?.[this.device()] ?? { x: 50, y: 50 }),
  );
  protected readonly focusX = computed(() => this.focus().map((focus) => focus.x));
  protected readonly focusY = computed(() => this.focus().map((focus) => focus.y));
  protected setFocus(change: { index: number; x: number; y: number }): void {
    const slide = this.visibleSlides()[change.index];
    if (!slide) return;
    this.framingChange.emit({ image: itemFramingKey('slides', slide, 'imageUrl'), focus: { x: change.x, y: change.y } });
  }
  protected readonly intervalMs = computed(
    () => settingNumber(this.section(), 'interval', 5) * 1000,
  );

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
