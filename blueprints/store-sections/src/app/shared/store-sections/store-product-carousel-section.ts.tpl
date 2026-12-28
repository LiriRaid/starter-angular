import { ChangeDetectionStrategy, Component, computed, inject } from '@angular/core';

import { SaButton } from '@shared/components';
import { sectionProducts, settingItems, settingNumber, settingText, shownProducts } from './section-content';
import { StripScroller } from './strip-scroller';
import { StoreEmpty } from './store-empty';
import { StoreImageFraming } from './store-image-framing';
import { StoreProductCard } from './store-product-card';
import { STORE_PRODUCTS } from './store-products';
import { StoreFramedSection } from './store-framed-section';

/** Una fila de productos que se recorre de lado con dos flechas; se ven cuatro, dos en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-product-carousel-section',
  imports: [SaButton, StripScroller, StoreEmpty, StoreImageFraming, StoreProductCard],
  template: `
    <div class="store-row">
      <h2 class="store-title">{{ text('heading') }}</h2>
      @if (text('buttonLabel')) {
        <sa-button
          styleClass="store-link"
          variant="text"
          [href]="text('buttonHref') || null"
          [disabled]="!text('buttonHref')"
          [label]="text('buttonLabel')"
          trailingIcon="ArrowRight"
          trailingIconSize="14"
        />
      }
    </div>
    @if (real()?.length === 0) {
      <__PREFIX__-store-empty actionLabel="Ir a la tienda" page="store" />
    } @else {
    <div class="store-strip-box">
      <div class="store-strip" saStripScroller #row="saStripScroller">
        @if (real(); as real) {
          @for (product of real; track product.id) {
            <__PREFIX__-store-product-card [product]="product" [photoChange]="text('photoChange') || 'fade'" />
          }
        } @else {
        @for (product of products(); track $index; let index = $index) {
          <div class="store-product">
            <img
              saImageFraming
              [section]="section()"
              [image]="productImage(index)"
              [frameKey]="'product:' + index"
              [preview]="preview()"
              [device]="device()"
              (framingChange)="framingChange.emit($event)"
              [src]="sized(product.image, 480)"
              alt=""
            />
            <span class="store-product-name">{{ product.name }}</span>
            <span class="store-product-price">{{ product.price }}</span>
          </div>
        }
        }
      </div>
      <sa-button
        class="store-arrow"
        [class.is-disabled]="row.atStart()"
        styleClass="store-arrow-button"
        icon="ChevronLeft"
        iconSize="18"
        ariaLabel="Productos anteriores"
        [disabled]="row.atStart()"
        (onClick)="row.move(-1)"
      />
      <sa-button
        class="store-arrow is-next"
        [class.is-disabled]="row.atEnd()"
        styleClass="store-arrow-button"
        icon="ChevronRight"
        iconSize="18"
        ariaLabel="Productos siguientes"
        [disabled]="row.atEnd()"
        (onClick)="row.move(1)"
      />
    </div>
    }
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
export class StoreProductCarouselSection extends StoreFramedSection {
  protected productImage(index: number): string {
    return settingItems(this.section(), 'products')[index]?.['imageUrl'] ?? '';
  }

  private readonly catalog = inject(STORE_PRODUCTS);
  protected readonly real = computed(() => {
    const catalog = this.catalog();
    return catalog ? shownProducts(catalog, this.section()) : null;
  });

  protected readonly products = computed(() =>
    sectionProducts(this.section(), settingNumber(this.section(), 'limit', 0)),
  );

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
