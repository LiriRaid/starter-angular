import { Location } from '@angular/common';
import { ChangeDetectionStrategy, Component, DestroyRef, computed, effect, inject, input, resource } from '@angular/core';
import { Title } from '@angular/platform-browser';
import { Router } from '@angular/router';

import { CartService, cartLineId } from '@shared/cart/cart.service';
import { CatalogService } from '@shared/catalog/catalog.service';
import { StoreProductView, type ProductChoice } from '@shared/store-sections/store-product-view';
import { NO_FILTERS, productKey, relatedProducts, type ProductQuery, type StoreProduct } from '@shared/store-sections/store-products';
import { StoreShell } from '@shared/store-shell/store-shell';
import { SITE_NAME } from '@shared/storefront/store-site';
import { StoreSeo } from '@shared/storefront/store-seo';

/** De dónde salen las que se sugieren: las de un tipo, o las últimas si va vacío. */
const suggested = (type: string): ProductQuery => ({ ...NO_FILTERS, type, page: 0, pageSize: 12 });

/** La página de un producto: trae sus datos y lleva al carrito o al pedido lo que se elija. */
@Component({
  selector: '__PREFIX__-product',
  imports: [StoreProductView, StoreShell],
  template: `
    <__PREFIX__-store-shell [wide]="true">
      <__PREFIX__-store-product-view
        [product]="product()"
        [related]="related()"
        [suggesting]="suggesting()"
        [missing]="missing()"
        [failed]="found.status() === 'error'"
        [liked]="liked()"
        (add)="add($event)"
        (buy)="buyNow($event)"
        (like)="like()"
        (retry)="found.reload()"
        (go)="go($event)"
      />
    </__PREFIX__-store-shell>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Product {
  /** Lo que la dirección dice del producto: su nombre, o su id en un enlace viejo. */
  readonly id = input.required<string>();

  private readonly catalog = inject(CatalogService);
  private readonly cart = inject(CartService);
  private readonly router = inject(Router);
  private readonly seo = inject(StoreSeo);
  private readonly title = inject(Title);
  private readonly location = inject(Location);

  protected readonly found = resource({ params: () => this.id(), loader: ({ params }) => this.catalog.product(params) });
  /** Mientras el navegador vuelve a leer, lo que mandó el servidor: la página no se borra para dibujarse otra vez. */
  private readonly known = computed(() => (this.found.hasValue() ? this.found.value() : this.catalog.cachedProduct(this.id())));
  protected readonly product = computed(() => this.known() ?? null);
  protected readonly missing = computed(() => this.known() === null && this.found.status() !== 'error');

  /** Lo que decide las sugeridas: el mismo producto leído otra vez no las vuelve a buscar. */
  private readonly subject = computed(() => this.product() ?? undefined, { equal: (a, b) => a?.id === b?.id && a?.type === b?.type });
  private readonly suggestions = resource({
    params: () => this.subject(),
    loader: async ({ params }) => {
      const pick = async (type: string) => (await this.catalog.search(suggested(type))).items;
      const same = params.type ? await pick(params.type) : [];
      const enough = relatedProducts(params, same);
      return enough.full ? enough.items : relatedProducts(params, [...same, ...(await pick(''))]).items;
    },
  });
  protected readonly related = computed<readonly StoreProduct[]>(() => (this.suggestions.hasValue() ? this.suggestions.value() : this.sentSuggestions()));
  /** Las sugeridas que ya buscó el servidor. */
  private readonly sentSuggestions = computed(() => {
    const product = this.product();
    if (!product) return [];
    const same = product.type ? this.catalog.cached(suggested(product.type))?.items : [];
    if (!same) return [];
    const enough = relatedProducts(product, same);
    if (enough.full) return enough.items;
    const rest = this.catalog.cached(suggested(''))?.items;
    return rest ? relatedProducts(product, [...same, ...rest]).items : enough.items;
  });
  /** Se están buscando y todavía no hay ninguna. */
  protected readonly suggesting = computed(() => this.suggestions.isLoading() && !this.related().length);
  protected readonly liked = computed(() => this.catalog.liked().has(this.product()?.id ?? ''));

  constructor() {
    inject(DestroyRef).onDestroy(() => this.seo.forgetProduct());
    effect(() => {
      const product = this.product();
      if (this.missing()) this.seo.apply(undefined);
      if (!product) return;
      this.title.setTitle(`${product.name} | ${SITE_NAME}`);
      const address = productKey(product);
      this.seo.apply({ id: product.id, name: product.name, slug: `product/${address}`, description: product.description }, product.images[0], product);
      // Un enlace con el id queda con el nombre, sin volver a cargar la ficha.
      if (address !== this.id()) this.location.replaceState(`/product/${address}`);
    });
  }

  protected add(choice: ProductChoice): void {
    this.cart.add(cartLineId(this.product()!.id, choice.size), choice.quantity);
  }

  protected buyNow(choice: ProductChoice): void {
    this.add(choice);
    void this.router.navigateByUrl('/shopping-cart/checkout');
  }

  protected like(): void {
    void this.catalog.toggleLike(this.product()!.id);
  }

  protected go(path: string): void {
    void this.router.navigateByUrl(path);
  }
}
