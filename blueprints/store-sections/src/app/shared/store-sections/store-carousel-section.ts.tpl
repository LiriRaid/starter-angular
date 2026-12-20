import { ChangeDetectionStrategy, Component, computed, input, output } from '@angular/core';

import { itemFramingKey, type ImageFocus, type StoreSection } from '@core/store-design/store-design';
import { SaCarousel } from '@shared/components';
import { settingItems, settingNumber, settingText } from './section-content';

/** Un carrusel de diapositivas, con el texto de la primera encima de la imagen. */
@Component({
  selector: '__PREFIX__-store-carousel-section',
  imports: [SaCarousel],
  template: `
    <div class="store-carousel" [attr.data-height]="text('height')">
      <sa-carousel [images]="images()" [fullscreenCover]="true" [framingEnabled]="preview()" [imageFocusY]="focusY()" (imageFocusChange)="setFocus($event)" [autoPlay]="section().settings['autoplay'] === true" [autoPlayDuration]="intervalMs()" />
      @if (slides()[0]; as slide) {
        <div class="store-carousel-overlay">
          @if (slide['heading']) {
            <h2 class="store-heading">{{ slide['heading'] }}</h2>
          }
          @if (slide['body']) {
            <p class="store-body">{{ slide['body'] }}</p>
          }
        </div>
      }
    </div>
  `,
  styles: `
    .store-carousel {
      position: relative;
      --carousel-aspect: 16 / 9;
    }

    .store-carousel[data-height='small'] {
      --carousel-aspect: 21 / 9;
    }

    .store-carousel[data-height='large'] {
      --carousel-aspect: 4 / 3;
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
      color: #fff;
      background: linear-gradient(transparent, rgb(0 0 0 / 0.55));
      pointer-events: none;
    }

    .store-carousel-overlay .store-body {
      color: rgb(255 255 255 / 0.85);
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreCarouselSection {
  readonly section = input.required<StoreSection>();
  readonly preview = input(false);
  readonly device = input<'desktop' | 'mobile'>('desktop');
  readonly framingChange = output<{ readonly image: string; readonly focus: ImageFocus }>();

  protected readonly slides = computed(() => settingItems(this.section(), 'slides'));
  /** La misma lista mientras las diapositivas no cambian: el carrusel compara por referencia. */
  protected readonly visibleSlides = computed(() => this.slides().filter((slide) => !!slide['imageUrl']));
  protected readonly images = computed(() => this.visibleSlides().map((slide) => slide['imageUrl'] ?? ''), {
    equal: (left, right) => left.length === right.length && left.every((image, index) => image === right[index]),
  });
  protected readonly focusY = computed(() => this.visibleSlides().map((slide) => this.section().framing?.[itemFramingKey('slides', slide, 'imageUrl')]?.[this.device()]?.y ?? 50));
  protected setFocus(change: { index: number; y: number }): void {
    const slide = this.visibleSlides()[change.index];
    if (!slide) return;
    const image = itemFramingKey('slides', slide, 'imageUrl');
    const current = this.section().framing?.[image]?.[this.device()] ?? { x: 50, y: 50 };
    this.framingChange.emit({ image, focus: { ...current, y: change.y } });
  }
  protected readonly intervalMs = computed(() => settingNumber(this.section(), 'interval', 5) * 1000);

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
