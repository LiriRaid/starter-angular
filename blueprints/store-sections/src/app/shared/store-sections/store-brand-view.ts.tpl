import { ChangeDetectionStrategy, Component, computed, effect, inject, input, linkedSignal, output, resource, untracked } from '@angular/core';

import { SaButton, SaPaginator } from '@shared/components';
import { SaSkeletonRegion } from '@shared/components/sa-skeleton-region/sa-skeleton-region';
import { sampleStoreProducts } from './section-content';
import { StoreAnimate } from './store-animate';
import { StoreProductCard } from './store-product-card';
import { NO_FILTERS, STORE_PRODUCTS, STORE_PRODUCT_SEARCH, pendingProduct, searchProducts, type ProductPage, type ProductQuery, type StoreProduct } from './store-products';

/** La dirección de la página de una marca. */
export const brandPath = (brand: string): string => `/brand/${encodeURIComponent(brand).replace(/\(/g, '%28').replace(/\)/g, '%29')}`;

/** Doce llenan las filas de cuatro y las de dos. */
const PAGE_SIZE = 12;

/**
 * La página de una marca: su nombre en una franja, cuántas productos tiene a la venta y todas ellas, de página en página.
 * Como la Tienda, en la tienda cada página la busca el servidor y en la vista previa se busca en la lista que hay.
 */
@Component({
  selector: '__PREFIX__-store-brand-view',
  imports: [SaButton, SaPaginator, SaSkeletonRegion, StoreAnimate, StoreProductCard],
  template: `
    <header class="brand-band store-enter">
      <h1 class="store-heading text-caption-2-regular">{{ brand() }}</h1>
    </header>

    <div class="brand-results" [saSkeletonRegion]="!failed() && !found()" [attr.aria-busy]="loading()" [attr.data-rises]="rises() ? '' : null">
      @if (failed()) {
        <div class="brand-empty" role="alert">
          <p>No pudimos cargar los productos.</p>
          <sa-button variant="outlined" styleClass="brand-retry" label="Reintentar" (onClick)="retry()" />
        </div>
      } @else if (!found()) {
        <p class="sr-only" role="status">Cargando…</p>
        <!-- La cuenta ocupa su renglón desde la carga: sin ella las prendas bajaban al llegar. -->
        <p class="brand-count" data-sk-dynamic aria-hidden="true">{{ placeholders().length }} productos</p>
        <div class="brand-grid" inert aria-hidden="true">
          @for (slot of placeholders(); track slot.id) {
            <__PREFIX__-store-product-card data-sk-row [product]="slot" />
          }
        </div>
      } @else if (!found()!.total) {
        <div class="brand-empty">
          <p>Todavía no hay productos de {{ brand() }}.</p>
          <a href="/store" (click)="navigate($event, '/store')">Ver la tienda</a>
        </div>
      } @else {
        <p class="brand-count" data-sk-dynamic>{{ found()!.total }} {{ found()!.total === 1 ? 'producto' : 'productos' }}</p>
        <div class="brand-grid">
          @for (product of found()!.items; track product.id) {
            <__PREFIX__-store-product-card [class.store-enter]="rises()" [style.--enter-delay.ms]="($index % 4) * 70" [appStoreAnimate]="'up'" [product]="product" />
          }
        </div>
        @if (found()!.total > pageSize) {
          <sa-paginator [page]="page()" [pageSize]="pageSize" [total]="found()!.total" itemLabel="productos" (pageSelect)="page.set($event - 1)" />
        }
      }
    </div>
  `,
  styles: `
    :host {
      display: block;
      /* Se acomoda por el ancho que tiene, igual en la tienda que en la vista previa de móvil. */
      container-type: inline-size;
      /* La franja empieza pegada al header: quita el borde de la página del header (1.5rem) y la separación del marco (0.75rem). */
      margin-top: -2.25rem;
    }

    .brand-band {
      display: flex;
      min-height: 16rem;
      align-items: center;
      justify-content: center;
      padding: 2rem 1.5rem;
      text-align: center;
      background: var(--store-soft);
    }

    .brand-band h1 {
      overflow-wrap: anywhere;
    }

    .brand-results {
      display: flex;
      width: min(100%, 90rem);
      flex-direction: column;
      gap: 1rem;
      margin: 0 auto;
      padding: 1.5rem 1.5rem 3rem;
    }

    .brand-count {
      font-size: var(--font-size-caption-2);
      letter-spacing: 0.12em;
      text-transform: uppercase;
      color: var(--store-muted);
    }

    .brand-grid {
      display: grid;
      grid-template-columns: repeat(4, minmax(0, 1fr));
      gap: 1.25rem 1rem;
    }

    .brand-empty {
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 1rem;
      padding: 4rem 1.5rem;
      text-align: center;
      color: var(--store-muted);
    }

    .brand-empty a {
      font-weight: 600;
      color: var(--store-text);
      text-decoration: underline;
    }

    @container (width < 48rem) {
      .brand-band {
        min-height: 9rem;
      }

      .brand-results {
        padding: 1rem 1rem 2rem;
      }

      .brand-grid {
        grid-template-columns: repeat(2, minmax(0, 1fr));
        gap: 1rem 0.625rem;
      }
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreBrandView {
  readonly brand = input.required<string>();
  /** Se pulsó un enlace: quién navega lo decide el que la usa. */
  readonly go = output<string>();
  /** Cuántas productos tiene la marca a la venta, cuando ya se sabe. */
  readonly counted = output<number>();

  private readonly products = inject(STORE_PRODUCTS);
  private readonly search = inject(STORE_PRODUCT_SEARCH);

  protected readonly pageSize = PAGE_SIZE;
  /** Lo que ya se conoce de la marca, para que cada tarjeta mida lo que va a medir; sin nada conocido, una fila de relleno. */
  protected readonly placeholders = computed<readonly StoreProduct[]>(() => {
    const known = searchProducts(this.products() ?? [], this.query()).items;
    if (!known.length) return Array.from({ length: 4 }, (_, index) => pendingProduct(index));
    return known.map(({ name, brand, price, sizes }, index) => ({ ...pendingProduct(index), name, brand, price, sizes }));
  });
  /** La página que se ve, desde 0; vuelve a la primera al cambiar de marca. */
  protected readonly page = linkedSignal({ source: () => this.brand(), computation: () => 0 });
  private readonly query = computed<ProductQuery>(() => ({ ...NO_FILTERS, brand: this.brand(), page: this.page(), pageSize: PAGE_SIZE }), {
    equal: (a, b) => a.brand === b.brand && a.page === b.page,
  });
  private readonly remote = resource({
    params: () => (this.search ? this.query() : undefined),
    loader: ({ params }) => this.search!.fetch(params),
  });
  protected readonly failed = computed(() => this.remote.status() === 'error');
  protected readonly loading = computed(() => this.remote.isLoading());
  private readonly current = computed<ProductPage | undefined>(() => {
    // En la vista previa sin productos, unos de muestra; la tienda nunca los muestra.
    if (!this.search) return searchProducts(this.products() ?? sampleStoreProducts(12), this.query());
    return (this.remote.hasValue() ? this.remote.value() : undefined) ?? this.search.cached(this.query());
  });
  /** La página que se pinta; mientras llega la siguiente de la misma marca, se queda la que había. */
  protected readonly found = linkedSignal<{ readonly brand: string; readonly page: ProductPage | undefined }, ProductPage | null>({
    source: () => ({ brand: this.brand(), page: this.current() }),
    computation: (next, previous) => next.page ?? (previous?.source.brand === next.brand ? previous.value : null),
  });
  /**
   * Los productos entran subiendo, salvo las que reemplazan a su skeleton: esas quedan en su sitio, porque arrancar
   * invisibles sería cargar dos veces. Se lee siempre, para saber que antes no había ninguna.
   */
  protected readonly rises = linkedSignal<ProductPage | null, boolean>({ source: this.found, computation: (_, previous) => previous?.source !== null });

  constructor() {
    effect(() => {
      const result = this.found();
      if (!result) return;
      untracked(() => this.counted.emit(result.total));
      // Si mientras se navega se despublicó algo, la página pedida puede ya no existir: se va a la última que hay.
      if (this.loading() || result.items.length || !result.total) return;
      untracked(() => this.page.set(Math.max(0, Math.ceil(result.total / PAGE_SIZE) - 1)));
    });
  }

  protected retry(): void {
    this.remote.reload();
  }

  protected navigate(event: MouseEvent, path: string): void {
    if (event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey) return;
    event.preventDefault();
    this.go.emit(path);
  }
}
