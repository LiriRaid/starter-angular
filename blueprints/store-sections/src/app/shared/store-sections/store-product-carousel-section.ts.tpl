import { ChangeDetectionStrategy, Component, computed, input, output } from '@angular/core';

import type { ImageFocus, StoreSection } from '@core/store-design/store-design';
import { SaButton } from '@shared/components';
import { sectionProducts, settingItems, settingNumber, settingText } from './section-content';
import { StripScroller } from './strip-scroller';
import { StoreImageFraming } from './store-image-framing';

/** Una fila de productos que se recorre de lado con dos flechas; se ven cuatro, dos en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-product-carousel-section',
  imports: [SaButton, StripScroller, StoreImageFraming],
  template: `
    <div class="store-row">
      <h2 class="store-title">{{ text('heading') }}</h2>
      @if (text('buttonLabel')) {
        <sa-button styleClass="store-link" variant="text" [href]="text('buttonHref') || null" [disabled]="!text('buttonHref')" [label]="text('buttonLabel')" trailingIcon="ArrowRight" trailingIconSize="14" />
      }
    </div>
    <div class="store-strip-box">
      <div class="store-strip" saStripScroller #row="saStripScroller">
        @for (product of products(); track $index; let index = $index) {
          <div class="store-product">
            <img storeImageFraming [section]="section()" [image]="productImage(index)" [frameKey]="'product:' + index" [preview]="preview()" [device]="device()" (framingChange)="framingChange.emit($event)" [src]="product.image" alt="" />
            <span class="store-product-name">{{ product.name }}</span>
            <span class="store-product-price">{{ product.price }}</span>
          </div>
        }
      </div>
      <sa-button class="store-arrow" [class.is-disabled]="row.atStart()" styleClass="store-arrow-button" icon="ChevronLeft" iconSize="18" ariaLabel="Productos anteriores" [disabled]="row.atStart()" (onClick)="row.move(-1)" />
      <sa-button class="store-arrow is-next" [class.is-disabled]="row.atEnd()" styleClass="store-arrow-button" icon="ChevronRight" iconSize="18" ariaLabel="Productos siguientes" [disabled]="row.atEnd()" (onClick)="row.move(1)" />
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

    .store-arrow:focus-within {
      outline: 2px solid var(--store-text);
      outline-offset: 2px;
    }

    .store-arrow.is-disabled {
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
  readonly preview = input(false);
  readonly device = input<'desktop' | 'mobile'>('desktop');
  readonly framingChange = output<{ readonly image: string; readonly focus: ImageFocus }>();
  protected productImage(index: number): string { return settingItems(this.section(), 'products')[index]?.['imageUrl'] ?? ''; }

  protected readonly products = computed(() => sectionProducts(this.section(), settingNumber(this.section(), 'limit', 0)));

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
