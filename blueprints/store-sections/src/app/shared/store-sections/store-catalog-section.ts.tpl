import { ChangeDetectionStrategy, Component, computed, inject, linkedSignal } from '@angular/core';

import { SaButton, SaPaginator } from '@shared/components';
import { sectionProducts, settingItems, settingNumber, settingText, shownProducts } from './section-content';
import { StoreAnimate } from './store-animate';
import { StoreEmpty } from './store-empty';
import { StoreImageFraming } from './store-image-framing';
import { StoreProductCard } from './store-product-card';
import { STORE_PRODUCTS } from './store-products';
import { StoreFramedSection } from './store-framed-section';

/** Una cuadrícula de productos con un enlace a ver todos; cuatro por fila, dos en un ancho de móvil. */
@Component({
  selector: '__PREFIX__-store-catalog-section',
  imports: [SaButton, SaPaginator, StoreAnimate, StoreEmpty, StoreImageFraming, StoreProductCard],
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
    @if (real(); as real) {
      @if (!real.length) {
        <__PREFIX__-store-empty actionLabel="Ir a la tienda" page="store" />
      }
      <div class="store-grid" style="--columns: 4; --columns-mobile: 2">
        @for (product of real.slice(first(), first() + perPage()); track product.id) {
          <__PREFIX__-store-product-card class="store-enter" [style.--enter-delay.ms]="($index % 4) * 70" [appStoreAnimate]="'up'" [product]="product" [photoChange]="text('photoChange') || 'fade'" />
        }
      </div>
    } @else {
    <div class="store-grid" style="--columns: 4; --columns-mobile: 2">
      @for (product of shown(); track first() + $index; let position = $index) {
        @let index = first() + position;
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
    </div>
    }
    @if (total() > perPage()) {
      <sa-paginator [page]="page()" [pageSize]="perPage()" [total]="total()" itemLabel="productos" (pageSelect)="page.set($event - 1)" />
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreCatalogSection extends StoreFramedSection {
  protected productImage(index: number): string {
    return settingItems(this.section(), 'products')[index]?.['imageUrl'] ?? '';
  }

  protected readonly products = computed(() =>
    sectionProducts(this.section(), settingNumber(this.section(), 'limit', 0)),
  );

  private readonly catalog = inject(STORE_PRODUCTS);
  /** Los productos publicados que pide la sección, hasta su cantidad; `null` sin catálogo. */
  protected readonly real = computed(() => {
    const catalog = this.catalog();
    return catalog ? shownProducts(catalog, this.section()) : null;
  });
  protected readonly total = computed(() => this.real()?.length ?? this.products().length);
  protected readonly perPage = computed(() => settingNumber(this.section(), 'perPage', 8));
  /** La página que se ve, desde 0; vuelve a la primera si cambia cuántos hay o cuántos van por página. */
  protected readonly page = linkedSignal({ source: () => `${this.total()}/${this.perPage()}`, computation: () => 0 });
  protected readonly first = computed(() => this.page() * this.perPage());
  protected readonly shown = computed(() => this.products().slice(this.first(), this.first() + this.perPage()));

  protected text(key: string): string {
    return settingText(this.section(), key);
  }
}
