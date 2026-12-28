import { NgTemplateOutlet, isPlatformServer } from '@angular/common';
import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, PLATFORM_ID, afterNextRender, computed, effect, inject, input, linkedSignal, resource, signal, untracked } from '@angular/core';
import { FormsModule } from '@angular/forms';

import type { StoreSection } from '@shared/store-design/store-design';
import { SaButton, SaInput, SaPaginator, SaSelect } from '@shared/components';
import { SaSkeletonRegion } from '@shared/components/sa-skeleton-region/sa-skeleton-region';
import { sampleStoreProducts, settingText } from './section-content';
import { StoreAnimate } from './store-animate';
import { StoreEmpty } from './store-empty';
import { StoreProductCard } from './store-product-card';
import { StoreShopMemory } from './store-shop-memory';
import { NO_FILTERS, STORE_PRODUCTS, STORE_PRODUCT_SEARCH, pendingProduct, searchProducts, type StoreProduct, type ProductFilters, type ProductPage, type ProductQuery, byName, bySize } from './store-products';

type FilterKey = Exclude<keyof ProductFilters, 'text'>;

const FILTERS: readonly { readonly key: FilterKey; readonly label: string }[] = [
  { key: 'category', label: 'Categoría' },
  { key: 'type', label: 'Tipo' },
  { key: 'brand', label: 'Marca' },
  { key: 'size', label: 'Variante' },
];

/** Lo que se espera a que se deje de escribir antes de pedir al servidor. */
const TYPING_PAUSE = 300;

/**
 * Los productos de una página: llenan las filas de 2, 3, 4, 6 y 9 columnas, que es lo que hay según el ancho. Así no hace
 * falta medir la pantalla y la página que mandó el servidor es la misma que pinta el navegador.
 */
const PAGE_SIZE = 36;

/** Qué productos hay en una página, para saber si es la misma. */
const garments = (page: ProductPage | null | undefined): string => page?.items.map((product) => product.id).join() ?? '';
// Tantos como una página: el footer queda fuera de la pantalla desde el principio.
const PLACEHOLDERS = Array.from({ length: PAGE_SIZE }, (_, index) => pendingProduct(index));

/** Deja el producto en medio moviendo solo lo que desplaza la Tienda: en la vista previa, el editor no se mueve. */
function centre(card: HTMLElement): void {
  const { body, defaultView: view } = card.ownerDocument;
  let box = card.parentElement;
  while (box && box !== body && !(box.scrollHeight > box.clientHeight && /(auto|scroll)/.test(view!.getComputedStyle(box).overflowY))) box = box.parentElement;
  const inner = box && box !== body ? box : null;
  const top = inner?.getBoundingClientRect().top ?? 0;
  const height = inner?.clientHeight ?? view!.innerHeight;
  const rect = card.getBoundingClientRect();
  (inner ?? view!).scrollBy?.({ top: rect.top - top - (height - rect.height) / 2, behavior: 'instant' });
}

/**
 * La tienda: a un lado los filtros (buscador, categoría, tipo, marca y variante) y al otro los productos, de página en
 * página. En un ancho de móvil los filtros se abren con un botón. Las opciones salen de los productos publicados. En la
 * tienda cada página la busca el servidor (`STORE_PRODUCT_SEARCH`); en la vista previa se busca en la lista que hay.
 */
@Component({
  selector: '__PREFIX__-store-shop-section',
  imports: [FormsModule, NgTemplateOutlet, SaButton, SaInput, SaPaginator, SaSelect, SaSkeletonRegion, StoreAnimate, StoreEmpty, StoreProductCard],
  template: `
    <div class="store-shop">
      @if (text('heading')) {
        <h2 class="store-title">{{ text('heading') }}</h2>
      }
      <div class="store-shop-layout">
        <aside class="store-shop-filters" [class.is-open]="open()" aria-label="Filtros">
          <sa-button class="store-shop-toggle" styleClass="store-shop-toggle-button" variant="outlined" icon="SlidersHorizontal" [label]="open() ? 'Ocultar filtros' : 'Filtros'" [ariaExpanded]="open()" (onClick)="open.set(!open())" />
          <div class="store-shop-fields">
            <sa-input [inputId]="id('text')" label="Buscar" variant="on" [value]="filters().text" (valueChange)="set('text', $event)" />
            @for (filter of filterFields(); track filter.key) {
              <sa-select [inputId]="id(filter.key)" [label]="filter.label" variant="on" [options]="filter.options" optionLabel="label" optionValue="value" [searchable]="false" [disabled]="waiting()" [ngModel]="filters()[filter.key]" (ngModelChange)="set(filter.key, $event)" />
            }
            @if (filtering()) {
              <sa-button variant="text" size="small" label="Quitar filtros" (onClick)="clear()" />
            }
          </div>
        </aside>
        <!-- Una sola región: el skeleton y los productos que lo reemplazan. -->
        <div class="store-shop-results" [saSkeletonRegion]="waiting()" [attr.aria-busy]="loading()" [attr.data-rises]="rises() ? '' : null" (click)="touch($event)">
          @if (failed()) {
            <__PREFIX__-store-empty icon="AlertCircle" title="No se pudieron cargar los productos" text="Revisa tu conexión e inténtalo de nuevo." />
            <sa-button class="store-shop-retry" variant="outlined" size="small" icon="Refresh" label="Reintentar" (onClick)="retry()" />
          } @else if (waiting()) {
            <p class="sr-only" role="status">Cargando productos…</p>
            <div class="store-shop-grid store-shop-skeleton" inert aria-hidden="true">
              @for (slot of placeholders(); track slot.id) {
                <__PREFIX__-store-product-card data-sk-row [product]="slot" />
              }
            </div>
          } @else if (!found()!.total && !filtering()) {
            <__PREFIX__-store-empty actionLabel="Ir al inicio" page="home" />
          } @else if (!found()!.total) {
            <p class="store-shop-status">No hay productos con esos filtros.</p>
          } @else {
            <div class="store-shop-grid">
              @for (product of found()!.items; track product.id) {
                <!-- Lo que dibujó el servidor se activa producto a producto, al acercarse: activar las 36 de una vez traba el teléfono. -->
                @if (byBlocks()) {
                  @defer (on immediate; hydrate on viewport) {
                    <ng-container *ngTemplateOutlet="garment; context: { $implicit: product, index: $index }" />
                  }
                } @else {
                  <ng-container *ngTemplateOutlet="garment; context: { $implicit: product, index: $index }" />
                }
              }
            </div>
            @if (found()!.total > pageSize) {
              <sa-paginator [page]="page()" [pageSize]="pageSize" [total]="found()!.total" itemLabel="productos" (pageSelect)="page.set($event - 1)" />
            }
          }
        </div>
      </div>
    </div>
    <ng-template #garment let-product let-index="index">
      <__PREFIX__-store-product-card [priority]="index < 4" [attr.data-product]="product.id" [class.store-enter]="rises()" [style.--enter-delay.ms]="(index % 6) * 70" [appStoreAnimate]="restored() ? 'none' : 'up'" [product]="product" [photoChange]="text('photoChange') || 'fade'" />
    </ng-template>
  `,
  styles: `
    .store-shop {
      display: flex;
      flex-direction: column;
      gap: 1.25rem;
    }

    .store-shop-layout {
      display: grid;
      grid-template-columns: minmax(12rem, 16rem) minmax(0, 1fr);
      align-items: start;
      gap: 1.5rem;
    }

    .store-shop-filters {
      --app-control-surface-bg: var(--store-card);
    }

    .store-shop-fields {
      display: flex;
      flex-direction: column;
      gap: 0.875rem;
    }

    .store-shop-toggle {
      display: none;
    }

    .store-shop-results {
      container: shop-results / inline-size;
      display: flex;
      min-width: 0;
      flex-direction: column;
      gap: 1.25rem;
    }

    .store-shop-grid {
      display: grid;
      grid-template-columns: repeat(2, minmax(0, 1fr));
      gap: 1rem 0.625rem;
    }

    @container shop-results (width >= 32rem) {
      .store-shop-grid {
        gap: 1.25rem 1rem;
      }
    }

    @container shop-results (width >= 42rem) {
      .store-shop-grid {
        grid-template-columns: repeat(3, minmax(0, 1fr));
      }
    }

    @container shop-results (width >= 57rem) {
      .store-shop-grid {
        grid-template-columns: repeat(4, minmax(0, 1fr));
      }
    }

    @container shop-results (width >= 86rem) {
      .store-shop-grid {
        grid-template-columns: repeat(6, minmax(0, 1fr));
      }
    }

    @container shop-results (width >= 130rem) {
      .store-shop-grid {
        grid-template-columns: repeat(9, minmax(0, 1fr));
      }
    }


    .store-shop-retry {
      align-self: center;
    }

    .store-shop-status {
      padding: 3rem 1rem;
      text-align: center;
      color: var(--store-muted);
    }

    @container store-section (width < 44rem) {
      .store-shop-layout {
        grid-template-columns: minmax(0, 1fr);
        gap: 1rem;
      }

      .store-shop-toggle {
        display: flex;
      }

      .store-shop-fields {
        display: none;
        padding-top: 0.875rem;
      }

      .store-shop-filters.is-open .store-shop-fields {
        display: flex;
      }
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreShopSection {
  readonly section = input.required<StoreSection>();
  private readonly products = inject(STORE_PRODUCTS);
  private readonly search = inject(STORE_PRODUCT_SEARCH);

  private readonly memory = inject(StoreShopMemory);
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);
  private readonly sectionId = computed(() => this.section().id);
  /** Lo que se dejó al irse a un producto, leído una vez al volver. */
  private readonly saved = computed(() => {
    const id = this.sectionId();
    return untracked(() => this.memory.recall(id));
  });
  protected readonly filters = linkedSignal<ProductFilters>(() => this.saved()?.filters ?? NO_FILTERS);
  /** Lo que ya se busca: va detrás de lo escrito mientras se sigue escribiendo. */
  private readonly applied = linkedSignal<ProductFilters>(() => this.saved()?.filters ?? NO_FILTERS);
  private typing: ReturnType<typeof setTimeout> | undefined;
  protected readonly open = signal(false);
  protected readonly pageSize = PAGE_SIZE;
  /**
   * Las filas del skeleton, con lo que el API ya dijo: al abrir cualquier página manda las 36 productos más nuevas
   * (`load_products`), que son la primera página de la Tienda. Con su nombre, marca y precio cada tarjeta mide lo que va a
   * medir. Con menos, son todas las que hay; sin ninguna, o buscando otra cosa, las de relleno.
   */
  protected readonly placeholders = computed<readonly StoreProduct[]>(() => {
    if (this.page() || this.filtering()) return PLACEHOLDERS;
    const known = [...(this.products() ?? [])].sort((a, b) => b.createdAt.localeCompare(a.createdAt)).slice(0, PAGE_SIZE);
    if (!known.length) return PLACEHOLDERS;
    return known.map(({ name, brand, price, sizes }, index) => ({ ...PLACEHOLDERS[index]!, name, brand, price, sizes }));
  });
  /** La página que se ve, desde 0; vuelve a la primera al filtrar. */
  protected readonly page = linkedSignal<ProductFilters, number>({ source: () => this.applied(), computation: (_, previous) => (previous ? 0 : (this.saved()?.page ?? 0)) });
  private readonly query = computed<ProductQuery>(() => ({ ...this.applied(), page: this.page(), pageSize: PAGE_SIZE }), {
    equal: (a, b) => JSON.stringify(a) === JSON.stringify(b),
  });
  private readonly remote = resource({
    params: () => (this.search ? this.query() : undefined),
    loader: ({ params }) => this.search!.fetch(params),
  });
  protected readonly failed = computed(() => this.remote.status() === 'error');
  protected readonly loading = computed(() => this.remote.isLoading());
  /** La página de lo que se busca ahora, si ya se tiene: la que respondió el servidor o la que mandó al cargar. */
  protected readonly current = computed<ProductPage | undefined>(() => {
    // En la vista previa sin productos, unos de muestra; la tienda nunca los muestra.
    if (!this.search) return searchProducts(this.products() ?? sampleStoreProducts(12), this.query());
    return (this.remote.hasValue() ? this.remote.value() : undefined) ?? this.search.cached(this.query()) ?? this.remembered();
  });
  /** La página que se pinta; mientras llega la siguiente, se queda la que había. `null` antes de la primera. */
  protected readonly found = linkedSignal<ProductPage | undefined, ProductPage | null>({
    source: this.current,
    computation: (next, previous) => next ?? previous?.value ?? null,
  });
  /** Todavía no hay nada que enseñar de lo que se busca. */
  protected readonly waiting = computed(() => !this.failed() && (!this.found() || (!this.found()!.total && !this.current())));
  /**
   * Los productos entran subiendo, salvo las que reemplazan a su skeleton: esas quedan en su sitio, porque arrancar
   * invisibles sería cargar dos veces. Tampoco las que el servidor ya pintó. Se lee siempre, para saber que antes no
   * había ninguna.
   */
  /** La sección llega ya dibujada: en el servidor y, en el navegador, al hidratar lo que mandó (su elemento trae contenido). */
  private readonly drawnByServer = isPlatformServer(inject(PLATFORM_ID)) || this.host.nativeElement.childElementCount > 0;
  /** Por bloques solo mientras se ve lo del servidor: otra página u otros filtros los dibuja el navegador, de una vez. */
  protected readonly byBlocks = linkedSignal<ProductPage | null, boolean>({
    source: this.found,
    computation: (found, previous) => (previous ? previous.value && garments(previous.source) === garments(found) : this.drawnByServer),
  });
  protected readonly rises = linkedSignal<ProductPage | null, boolean>({ source: this.found, computation: (_, previous) => (previous ? !!previous.source?.items.length && !untracked(this.restored) : !untracked(() => this.search?.cached(this.query()) ?? this.saved()?.result)) });
  /** Se ve la página a la que se volvió: ya está en su sitio, ni sube ni aparece otra vez. */
  protected readonly restored = computed(() => {
    const saved = this.saved();
    return !!saved?.result && saved.page === this.page() && saved.filters === this.applied();
  });
  protected readonly filterFields = computed(() => {
    const options = this.found()?.options;
    return FILTERS.map((filter) => ({
      ...filter,
      options: [{ label: 'Todas', value: '' }, ...[...(options?.[filter.key] ?? [])].sort(filter.key === 'size' ? bySize : byName).map((value) => ({ label: value, value }))],
    })).filter((filter) => (!options && this.waiting()) || filter.options.length > 1);
  });
  protected readonly filtering = computed(() => Object.values(this.applied()).some((value) => value !== ''));

  constructor() {
    inject(DestroyRef).onDestroy(() => clearTimeout(this.typing));
    // Si mientras se navega se despublicó algo, la página pedida puede ya no existir: se va a la última que hay.
    effect(() => {
      const result = this.found();
      if (this.loading() || !result || result.items.length || !result.total) return;
      untracked(() => this.page.set(Math.max(0, Math.ceil(result.total / PAGE_SIZE) - 1)));
    });
    effect(() => {
      const visit = { filters: this.applied(), page: this.page(), result: this.found() };
      const id = this.sectionId();
      untracked(() => {
        const before = this.memory.recall(id);
        this.memory.keep(id, { ...visit, product: before?.page === visit.page && before.filters === visit.filters ? before.product : undefined });
      });
    });
    // Al volver, el producto que se abrió queda a la vista. Espera un turno: el router sube la página al navegar.
    afterNextRender(() => {
      const product = this.saved()?.product;
      if (!product) return;
      setTimeout(() => {
        const card = Array.from(this.host.nativeElement.querySelectorAll<HTMLElement>('[data-product]')).find((entry) => entry.dataset['product'] === product);
        if (card) centre(card);
      });
    });
  }

  /** La página recordada, mientras se vuelve a preguntar por ella. */
  private remembered(): ProductPage | undefined {
    const saved = this.saved();
    return saved && saved.page === this.page() && saved.filters === this.applied() ? (saved.result ?? undefined) : undefined;
  }

  protected touch(event: Event): void {
    // Solo el enlace al producto la abre; su corazón o su variante, no.
    const product = (event.target as Element).closest('a')?.closest<HTMLElement>('[data-product]')?.dataset['product'];
    const visit = this.memory.recall(this.sectionId());
    if (product && visit) this.memory.keep(this.sectionId(), { ...visit, product });
  }

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected id(name: string): string {
    return `store-shop-${this.section().id}-${name}`;
  }

  set(key: keyof ProductFilters, value: string): void {
    this.filters.update((current) => ({ ...current, [key]: value }));
    clearTimeout(this.typing);
    // Solo el texto espera, y solo si buscar cuesta una petición.
    if (key === 'text' && this.search) this.typing = setTimeout(() => this.applied.set(this.filters()), TYPING_PAUSE);
    else this.applied.set(this.filters());
  }

  clear(): void {
    clearTimeout(this.typing);
    this.filters.set(NO_FILTERS);
    this.applied.set(NO_FILTERS);
  }

  protected retry(): void {
    this.remote.reload();
  }
}
