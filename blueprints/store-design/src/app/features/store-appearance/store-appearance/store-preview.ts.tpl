import { ChangeDetectionStrategy, Component, ElementRef, computed, effect, inject, input, linkedSignal, output, signal, untracked } from '@angular/core';

import { storeChat, type StoreSection } from '@shared/store-design/store-design';
import { StoreDesignService } from '@shared/store-design/store-design.service';
import {
  FACTORY_STORE_LOOK,
  storeVariables,
  type StoreLook,
  type StoreMode,
} from '@shared/store-design/store-theme';
import { SaIcon } from '@shared/components';
import { STORE_PAGES } from '@shared/store-sections/store-empty';
import { StoreCartDrawer } from '@shared/store-sections/store-cart-drawer';
import { StoreCartPanel } from '@shared/store-sections/store-cart-panel';
import { STORE_HEADER_OPEN, type StoreHeaderTarget } from '@shared/store-sections/store-header-open';
import { StoreSignIn } from '@shared/store-sections/store-sign-in';
import { StoreCheckoutView } from '@shared/store-sections/account/store-checkout-view';
import { StoreOrdersView } from '@shared/store-sections/account/store-orders-view';
import { StoreProfileView } from '@shared/store-sections/account/store-profile-view';
import { providePreviewAccount } from './preview-account';
import { providePreviewChat } from './preview-chat';
import { StoreChat } from '@shared/store-sections/chat/store-chat';
import { provideStoreSearch, sampleProductSearch, searchInProducts } from '@shared/store-sections/store-search';
import { StoreShopMemory } from '@shared/store-sections/store-shop-memory';
import { StoreBrandView } from '@shared/store-sections/store-brand-view';
import { StorePageFrame } from '@shared/store-sections/store-page-frame';
import { StoreProductView } from '@shared/store-sections/store-product-view';
import { STORE_PRODUCTS, STORE_PRODUCT_LINK, relatedProducts, type StoreProductLink } from '@shared/store-sections/store-products';
import { StoreSections } from '@shared/store-sections/store-sections';

/** Las pantallas propias de la tienda (no salen de bloques): se ven aquí con los colores, el header y el footer publicados. */
export const STORE_SCREENS = [
  { id: 'sign-in', label: 'Entrar', path: '/sign-in' },
  { id: 'profile', label: 'Tu cuenta', path: '/profile' },
  { id: 'orders', label: 'Mis pedidos', path: '/orders' },
  { id: 'checkout', label: 'Confirmar pedido', path: '/shopping-cart/checkout' },
] as const;
export type StoreScreen = (typeof STORE_SCREENS)[number]['id'];

/** Un enlace escrito a mano puede traer un `%` suelto: entonces se toma como está. */
function decoded(text: string): string {
  try {
    return decodeURIComponent(text);
  } catch {
    return text;
  }
}

/**
 * La portada de la tienda dibujada con el borrador, dentro del backoffice: las mismas secciones que dibuja la tienda
 * (`shared/store-sections`), con navegación de páginas del editor cuando se habilita. Cada sección pasa a su aspecto de móvil según el ancho que tiene.
 * Cuando navega, los botones «Tu cuenta» y «Carrito» abren las mismas pantallas que en la tienda, con datos de muestra.
 */
@Component({
  selector: '__PREFIX__-store-preview',
  imports: [SaIcon, StoreBrandView, StoreCartDrawer, StoreCartPanel, StoreChat, StoreCheckoutView, StoreOrdersView, StorePageFrame, StoreProductView, StoreProfileView, StoreSections, StoreSignIn],
  template: `
    <div class="store-preview-overlay">
      <div class="store-preview-window" [style.height]="windowHeight()">
        <__PREFIX__-store-cart-drawer [contained]="true" [colors]="pageStyle()" [visible]="navigable() && cart()" (visibleChange)="cart.set($event)">
          <__PREFIX__-store-cart-panel (closed)="cart.set(false)" />
        </__PREFIX__-store-cart-drawer>
        <!-- El chat flotante, como en la tienda, en la esquina del marco. -->
        @if (navigable() && hasVisible() && chatLook(); as chat) {
          <__PREFIX__-store-chat contained [heading]="chat.title" [subheading]="chat.subtitle" [logo]="chat.logo" />
        }
      </div>
    </div>
    @if (hasVisible() && navigable() && product(); as shown) {
      <__PREFIX__-store-page-frame class="store-preview-account" [style]="pageStyle()" [sections]="sections()" [look]="look()" [preview]="true" [wide]="true" previewPath="/product" [previewDevice]="device()" (previewNavigate)="navigate($event)" (modeChange)="modeChange.emit($event)">
        <__PREFIX__-store-product-view [product]="shown" [related]="related()" (go)="navigate($event)" />
      </__PREFIX__-store-page-frame>
    } @else if (hasVisible() && navigable() && brand(); as name) {
      <__PREFIX__-store-page-frame class="store-preview-account" [style]="pageStyle()" [sections]="sections()" [look]="look()" [preview]="true" [wide]="true" previewPath="/brand" [previewDevice]="device()" (previewNavigate)="navigate($event)" (modeChange)="modeChange.emit($event)">
        <__PREFIX__-store-brand-view [brand]="name" (go)="navigate($event)" />
      </__PREFIX__-store-page-frame>
    } @else if (hasVisible() && screen(); as shown) {
      <__PREFIX__-store-page-frame class="store-preview-account" [style]="pageStyle()" [sections]="sections()" [look]="look()" [preview]="true" [wide]="shown === 'orders' || shown === 'checkout'" [fit]="true" [centered]="shown === 'sign-in'" [previewPath]="screenPath()" [previewDevice]="device()" (previewNavigate)="navigate($event)" (modeChange)="modeChange.emit($event)">
        @switch (shown) {
          @case ('sign-in') {
            <h1 class="store-heading">Tu cuenta</h1>
            <__PREFIX__-store-sign-in />
          }
          @case ('profile') {
            <__PREFIX__-store-profile-view />
          }
          @case ('orders') {
            <__PREFIX__-store-orders-view />
          }
          @case ('checkout') {
            <__PREFIX__-store-checkout-view />
          }
        }
      </__PREFIX__-store-page-frame>
    } @else if (hasVisible()) {
      <__PREFIX__-store-sections
        [sections]="sections()"
        [look]="look()"
        [preview]="true"
        [previewPath]="previewPath()"
        [previewDevice]="device()"
        (previewNavigate)="navigate($event)"
        (imageFramingChange)="
          design.setImageFocus($event.sectionId, $event.image, $event.device, $event.focus)
        "
        (modeChange)="modeChange.emit($event)"
      />
    } @else {
      <div class="store-preview-empty" [style]="pageStyle()">
        <sa-icon name="Monitor" size="32" color="var(--store-subtle)" />
        <p>Las secciones visibles de la portada se ven aquí mientras las editas.</p>
      </div>
    }
  `,
  styleUrl: './store-preview.css',
  providers: [
    // La vista previa recuerda por su cuenta dónde iba en la Tienda.
    StoreShopMemory,
    { provide: STORE_PAGES, useFactory: () => inject(StoreDesignService).pages },
    provideStoreSearch(() => {
      const catalog = inject(STORE_PRODUCTS, { optional: true });
      // Los productos del panel; sin ninguna publicada, las de muestra.
      return (term) => (catalog?.()?.length ? searchInProducts(catalog()!, term) : sampleProductSearch(term));
    }),
    {
      provide: STORE_PRODUCT_LINK,
      useFactory: (): StoreProductLink => {
        const preview = inject(StorePreview);
        return { href: (key) => `/product/${key}`, open: (key) => preview.openProduct(key) };
      },
    },
    providePreviewChat(() => inject(StorePreview).pageStyle),
    providePreviewAccount(() => {
      const preview = inject(StorePreview);
      return (path) => preview.navigate(path);
    }),
    {
      provide: STORE_HEADER_OPEN,
      useFactory: () => {
        const preview = inject(StorePreview);
        return (target: StoreHeaderTarget) => preview.open(target);
      },
    },
  ],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StorePreview {
  protected readonly design = inject(StoreDesignService);
  private readonly shop = inject(StoreShopMemory);
  /** La pantalla propia de la tienda que se quiere ver, elegida en el editor. */
  readonly show = input<StoreScreen | ''>('');
  /** Elegir otra página o pantalla en el editor manda sobre lo que se navegó. */
  protected readonly screen = linkedSignal<{ page: string; show: StoreScreen | '' }, StoreScreen | ''>({
    source: () => ({ page: this.design.activePageId(), show: this.show() }),
    computation: ({ show }) => show,
  });
  protected readonly screenPath = computed(() => STORE_SCREENS.find((item) => item.id === this.screen())?.path ?? '/home');
  protected readonly cart = signal(false);
  private readonly catalog = inject(STORE_PRODUCTS, { optional: true });
  /** El producto cuya ficha se ve; elegir otra página en el editor la cierra. */
  private readonly openedProduct = linkedSignal({ source: () => this.design.activePageId(), computation: () => '' });
  /** La marca cuya página se ve. */
  private readonly openBrandName = linkedSignal({ source: () => this.design.activePageId(), computation: () => '' });
  protected readonly brand = this.openBrandName.asReadonly();
  protected readonly product = computed(() => this.catalog?.()?.find((item) => item.id === this.openedProduct() || item.slug === this.openedProduct()) ?? null);
  protected readonly related = computed(() => {
    const product = this.product();
    return product ? relatedProducts(product, this.catalog?.() ?? []).items : [];
  });
  /** El alto que se ve del marco: el carrito lo ocupa entero, aunque la página de debajo sea más larga. */
  protected readonly windowHeight = signal<string | null>(null);
  readonly sections = input.required<readonly StoreSection[]>();
  /** Los colores con los que se pinta; sin ellos, los de fábrica. */
  readonly look = input<StoreLook>(FACTORY_STORE_LOOK);
  readonly previewPath = computed(() => '/' + (this.design.pages().find(page => page.id === this.design.activePageId())?.slug ?? 'home'));
  readonly navigable = input(false);
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);

  constructor() {
    // Como en la tienda: ir a otra página olvida dónde se iba en la Tienda.
    effect(() => {
      this.design.activePageId();
      this.show();
      untracked(() => this.shop.forget());
    });
    // Con el carrito abierto: la página de debajo no se desplaza, como en la tienda, y el panel sigue el alto del marco,
    // que cambia al pasar de móvil a escritorio o al cambiar la ventana.
    effect((onCleanup) => {
      // La ventana sigue el alto del marco: ahí se pegan el carrito y el chat.
      // El carrito se lee siempre: al abrirlo se vuelve a buscar el marco y a medirlo.
      const cart = this.cart();
      const frame = this.navigable() ? this.frame() : null;
      if (!frame) return;
      const measure = () => this.windowHeight.set(frame.clientHeight ? `${frame.clientHeight}px` : null);
      measure();
      const observer = typeof ResizeObserver === 'undefined' ? null : new ResizeObserver(measure);
      observer?.observe(frame);
      const before = frame.style.overflow;
      if (cart) frame.style.overflow = 'hidden';
      onCleanup(() => {
        observer?.disconnect();
        frame.style.overflow = before;
      });
    });
  }

  /** Solo la vista previa que navega abre la cuenta y el carrito. */
  open(target: StoreHeaderTarget): void {
    if (!this.navigable()) return;
    // La cuenta es una página: cierra la ficha o la marca que se veía.
    if (target === 'account') {
      this.shop.forget();
      this.openedProduct.set('');
      this.openBrandName.set('');
      this.screen.set('profile');
    } else this.cart.set(true);
  }

  openProduct(id: string): void {
    if (!this.navigable()) return;
    this.screen.set('');
    this.openBrandName.set('');
    this.openedProduct.set(id);
    const frame = this.frame();
    if (frame) frame.scrollTop = 0;
  }

  private openBrand(name: string): void {
    this.openBrandName.set(name);
    const frame = this.frame();
    if (frame) frame.scrollTop = 0;
  }

  private frame(): HTMLElement | null {
    return this.host.nativeElement.closest<HTMLElement>('.store-preview-frame, .store-items-frame');
  }

  navigate(href: string): void {
    if (!this.navigable()) return;
    this.screen.set('');
    this.openedProduct.set('');
    this.openBrandName.set('');
    const path = href.split(/[?#]/, 1)[0]?.replace(/\/+$/, '') || '/';
    const own = STORE_SCREENS.find((item) => item.path === path || (item.id === 'profile' && path.startsWith('/profile/')));
    if (own) {
      this.shop.forget();
      this.screen.set(own.id);
      const top = this.frame();
      if (top) top.scrollTop = 0;
      return;
    }
    // El enlace de un producto llega aquí también: abre su ficha, como en la tienda.
    const garment = /^\/product\/([^/]+)$/.exec(path)?.[1];
    if (garment) return this.openProduct(garment);
    const brand = /^\/brand\/([^/]+)$/.exec(path)?.[1];
    if (brand) {
      this.shop.forget();
      return this.openBrand(decoded(brand));
    }
    const slug = path === '/' ? 'home' : path.slice(1);
    const page = this.design.pages().find((page) => page.slug === slug);
    if (!page) return;
    this.design.selectPage(page.id);
    const frame = this.frame();
    if (frame) frame.scrollTop = 0;
  }

  readonly device = input<'desktop' | 'mobile'>('desktop');

  /** Se pulsó el botón del header que cambia entre claro y oscuro. */
  readonly modeChange = output<StoreMode>();

  protected readonly hasVisible = computed(() =>
    this.sections().some((section) => section.visible),
  );
  readonly pageStyle = computed(() => storeVariables(this.look()));
  protected readonly chatLook = computed(() => storeChat(this.sections()));
}
