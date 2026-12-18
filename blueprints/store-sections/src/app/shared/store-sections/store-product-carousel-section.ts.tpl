import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { SaIcon } from '@shared/components';
import { sampleProducts, settingNumber, settingText } from './section-content';
import { StripScroller } from './strip-scroller';

/** Una fila de productos que se recorre de lado con dos flechas; se ven cuatro, dos en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-product-carousel-section',
  imports: [SaIcon, StripScroller],
  template: `
    <div class="store-row">
      <h2 class="store-title">{{ text('heading') }}</h2>
      @if (text('buttonLabel')) {
        <a class="store-link" [attr.href]="text('buttonHref') || null">{{ text('buttonLabel') }} <sa-icon name="ArrowRight" size="14" /></a>
      }
    </div>
    <div class="store-strip-box">
      <div class="store-strip" saStripScroller #row="saStripScroller">
        @for (product of products(); track $index) {
          <div class="store-product">
            <img [src]="product.image" alt="" />
            <span class="store-product-name">{{ product.name }}</span>
            <span class="store-product-price">{{ product.price }}</span>
          </div>
        }
      </div>
      <button type="button" class="store-arrow" aria-label="Productos anteriores" [disabled]="row.atStart()" (click)="row.move(-1)">
        <sa-icon name="ChevronLeft" size="18" />
      </button>
      <button type="button" class="store-arrow is-next" aria-label="Productos siguientes" [disabled]="row.atEnd()" (click)="row.move(1)">
        <sa-icon name="ChevronRight" size="18" />
      </button>
    </div>
  `,
  styles: `
    /* Las flechas, a los lados y a la altura de las fotos. */
    .store-strip-box {
      position: relative;
    }

    .store-arrow {
      position: absolute;
      top: calc(50% - 1.5rem);
      left: 0.5rem;
      display: flex;
      width: 2.25rem;
      height: 2.25rem;
      cursor: pointer;
      align-items: center;
      justify-content: center;
      border: 1px solid var(--store-border);
      border-radius: 999px;
      color: var(--store-text);
      background: var(--store-card);
      box-shadow: 0 6px 18px -8px rgb(0 0 0 / 0.35);
      transition:
        opacity 0.2s ease,
        background-color 0.2s ease;
    }

    .store-arrow.is-next {
      right: 0.5rem;
      left: auto;
    }

    .store-arrow:hover {
      background: var(--store-soft);
    }

    .store-arrow:focus-visible {
      outline: 2px solid var(--store-text);
      outline-offset: 2px;
    }

    .store-arrow:disabled {
      opacity: 0;
      pointer-events: none;
    }

    /* Se ven \`--visible\` productos y un poco del siguiente. */
    .store-strip {
      --visible: 4;

      display: grid;
      grid-auto-columns: calc((100% - (var(--visible) - 1) * 0.75rem) / (var(--visible) + 0.25));
      grid-auto-flow: column;
      gap: 0.75rem;
      overflow-x: auto;
      scroll-snap-type: x mandatory;
      scrollbar-width: none;
    }

    .store-strip > * {
      scroll-snap-align: start;
    }

    @container store-section (width < 36rem) {
      .store-strip {
        --visible: 2;
      }
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreProductCarouselSection {
  readonly section = input.required<StoreSection>();

  protected readonly products = computed(() => sampleProducts(settingNumber(this.section(), 'limit', 0)));

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
