import { ChangeDetectionStrategy, Component, ElementRef, Injector, ViewEncapsulation, afterNextRender, computed, effect, inject, input, output, signal, viewChild } from '@angular/core';
import { FormControl } from '@angular/forms';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { NavigationEnd, Router } from '@angular/router';

import type { StoreSection } from '@shared/store-design/store-design';
import { STORE_PRODUCT_LINK } from './store-products';
import { FACTORY_STORE_LOOK, type StoreLook, type StoreMode } from '@shared/store-design/store-theme';
import { SaSearch, SaSiteHeader, type SaSearchResult, type SaSiteHeaderAction, type SaSiteHeaderLink } from '@shared/components';
import { settingItems, settingNumber, settingText } from './section-content';
import { brandFontOf } from './store-brand-font';
import { STORE_CART_COUNT } from './store-cart';
import { STORE_HEADER_OPEN } from './store-header-open';
import { STORE_SEARCH_SOURCE } from './store-search';
import { STORE_IMAGE } from './store-image';

/** Los botones del header, cada uno con el ajuste que lo muestra. El número del carrito lo pone `actions`. */
const HEADER_ACTIONS: readonly (SaSiteHeaderAction & { readonly setting: string })[] = [
  { setting: 'showAccount', id: 'account', icon: 'User', label: 'Tu cuenta' },
  { setting: 'showCart', id: 'cart', icon: 'ShoppingCart', label: 'Carrito' },
];

const CART_ACTION = 'cart';
/** Más unidades que estas no caben en el círculo. */
const MAX_BADGE = 99;

const MODE_ACTION = 'mode';

/** Marca rutas internas completas o descendientes, sin confundir /tienda con /tiendas. */
export function isStoreLinkActive(href: string, currentUrl: string): boolean {
  if (!href.startsWith('/') || href.startsWith('//')) return false;
  const path = (value: string): string => value.split(/[?#]/, 1)[0]?.replace(/\/+$/, '') || '/';
  const target = path(href);
  const current = path(currentUrl);
  return current === target || (target !== '/' && current.startsWith(`${target}/`));
}

/**
 * El header de la tienda: marca, enlaces y botones; con el cambio de modo si la tienda lo deja al visitante. El buscador va
 * primero entre los botones: es un `sa-search` colapsado que al pulsarlo se abre hacia la izquierda y, al escribir, lista
 * lo que da `STORE_SEARCH_SOURCE` en su popover. Los colores y los tamaños son los de la sección (`--store-*`).
 */
@Component({
  selector: '__PREFIX__-store-header-section',
  imports: [SaSearch, SaSiteHeader],
  template: `
    <sa-site-header class="store-header" homeHref="/home" [actionsInMenu]="true" [mobileMenuActionIds]="['account']" [brand]="text('brand')" [style.--sa-site-header-brand-font]="brandFont()" [logoUrl]="sized(text('logoUrl'), 112) || undefined" [links]="links()" [actions]="actions()" [mode]="text('mode') === 'fixed' ? 'fixed' : 'pill'" ariaLabel="Navegación de la tienda" (actionClick)="onAction($event)">
      @if (section().settings['showSearch'] === true) {
        <div site-header-desktop class="store-desktop-search">
          <sa-search class="store-header-search" [control]="searchControl" [mode]="searchOpen() ? 'input' : 'collapsed'" [widthRem]="searchWidth()" placeholder="Buscar productos" [source]="searchSource" resultsLabel="Productos" (collapsedSearchClick)="openSearch()" (resultSelect)="onResult($event)" (keydown.escape)="onSearchEscape($event)" (focusin)="onSearchFocusIn()" (focusout)="onSearchFocusOut($event)" />
        </div>
      }
      @if (section().settings['showSearch'] === true) {
        <div site-header-mobile class="store-mobile-search">
          <sa-search class="store-header-search" [control]="searchControl" mode="input" placeholder="Buscar productos" [source]="searchSource" resultsLabel="Productos" (resultSelect)="onResult($event)" (keydown.escape)="onSearchEscape($event)" (focusin)="onSearchFocusIn()" (focusout)="onSearchFocusOut($event)" />
        </div>
      }
    </sa-site-header>
  `,
  styles: `
    /* Las letras que puede llevar el nombre de la tienda, servidas por el sitio: cada una se descarga solo si se usa. */
    @font-face { font-family: 'Store Cinzel'; font-weight: 400 900; font-display: block; src: url('/assets/fonts/cinzel-latin-v1.woff2') format('woff2'); }
    @font-face { font-family: 'Store Playfair'; font-weight: 400 900; font-display: block; src: url('/assets/fonts/playfair-display-latin-v1.woff2') format('woff2'); }
    @font-face { font-family: 'Store Cormorant'; font-weight: 300 700; font-display: block; src: url('/assets/fonts/cormorant-garamond-latin-v1.woff2') format('woff2'); }
    @font-face { font-family: 'Store Great Vibes'; font-weight: 400; font-display: block; src: url('/assets/fonts/great-vibes-latin-v1.woff2') format('woff2'); }

    /* «sa-site-header.store-header» pesa más que «.sa-site-header-host», que llega después y pone los de la aplicación. */
    sa-site-header.store-header {
      --sa-site-header-bg: var(--store-bg);
      --sa-site-header-text: var(--store-text);
      --sa-site-header-muted: var(--store-muted);
      --sa-site-header-border: var(--store-border);
      --sa-site-header-accent: var(--store-primary);
      --sa-site-header-on-accent: var(--store-on-primary);
      --sa-site-header-brand-size: var(--store-brand-size, var(--font-size-body-1));
      --sa-site-header-logo-height: var(--store-logo-height, 2rem);
      --sa-site-header-link-size: var(--store-links-size, var(--font-size-caption-1));
      --sa-site-header-action-size: var(--store-button-height, 2.25rem);
    }

    /* El buscador, el campo y su popover con los colores de la tienda, no con los de la aplicación. */
    sa-site-header.store-header .store-header-search {
      --sa-search-height: var(--sa-site-header-action-size);
      --sa-search-radius: 999px;
      --sa-search-panel-radius: var(--radius-2xl);
      --app-search-input-bg: transparent;
      --app-search-input-border: var(--store-control-border);
      --app-search-input-text: var(--store-text);
      --app-placeholder-color: var(--store-subtle);
      --app-action-icon-color: var(--store-muted);
      --app-control-focus-ring: color-mix(in srgb, var(--store-control-border) 60%, transparent);
      --app-panel-bg: var(--store-card);
      --app-border-color: var(--store-border);
      --app-text-color: var(--store-text);
      --app-text-muted: var(--store-muted);
      --app-text-subtle: var(--store-subtle);
      --app-text-primary: var(--store-primary);
      --app-sidebar-hover-bg: var(--store-soft);
    }

    sa-site-header.store-header .store-desktop-search .store-header-search.sa-search--input {
      width: min(var(--sa-search-width, 16rem), 45cqi);
      max-width: none;
    }

    sa-site-header.store-header .store-mobile-search .store-header-search.sa-search--input {
      width: 100%;
      max-width: none;
    }

    /* Cerrado es un botón más del header. */
    sa-site-header.store-header .store-header-search .sa-search-btn.sa-btn {
      width: var(--sa-site-header-action-size);
      min-width: var(--sa-site-header-action-size);
      height: var(--sa-site-header-action-size);
      border-color: transparent;
      border-radius: 999px;
      color: var(--sa-site-header-icon);
      background: transparent;
      box-shadow: none;
    }

    sa-site-header.store-header .store-header-search .sa-search-btn.sa-btn:not(.sa-disabled):hover {
      border-color: transparent;
      color: var(--sa-site-header-text);
      background: color-mix(in srgb, var(--sa-site-header-accent) 14%, transparent);
    }

    sa-site-header.store-header .store-header-search .sa-search-btn.sa-btn :is(sa-icon, svg) {
      color: inherit;
    }
  `,
  encapsulation: ViewEncapsulation.None,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreHeaderSection {
  protected readonly sized = inject(STORE_IMAGE);
  readonly section = input.required<StoreSection>();
  protected searchWidth(): number {
    return settingNumber(this.section(), 'searchWidth', 16);
  }
  /** El modo que se ve decide el icono del botón que lo cambia. */
  readonly look = input<StoreLook>(FACTORY_STORE_LOOK);
  /** En la vista previa un resultado del buscador no lleva a ningún lado. */
  readonly preview = input(false);
  readonly previewPath = input('/home');

  /** Se pulsó el botón que cambia entre claro y oscuro: trae el modo al que se pasa. */
  readonly modeChange = output<StoreMode>();

  protected readonly searchSource = inject(STORE_SEARCH_SOURCE);
  protected readonly searchControl = new FormControl<string | null>('');
  /** El campo del buscador está abierto. */
  protected readonly searchOpen = signal(false);
  private openingSearch = false;
  /** La app ya corre en el navegador: desde entonces se sabe el modo del visitante. */
  private readonly running = signal(false);

  private readonly router = inject(Router, { optional: true });
  private readonly cartCount = inject(STORE_CART_COUNT);
  private readonly open = inject(STORE_HEADER_OPEN);
  private readonly currentUrl = signal(this.router?.url ?? '/');
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);
  private readonly injector = inject(Injector);
  private readonly search = viewChild(SaSearch);
  /** Se cerró con Escape: cuando vuelva a ser botón, el foco va a él. */
  private readonly refocusSearch = signal(false);

  constructor() {
    afterNextRender(() => this.running.set(true));
    this.router?.events.pipe(takeUntilDestroyed()).subscribe((event) => {
      if (event instanceof NavigationEnd) this.currentUrl.set(event.urlAfterRedirects);
    });
    effect(() => {
      if (!this.refocusSearch() || !this.search()?.renderCollapsed()) return;
      this.refocusSearch.set(false);
      afterNextRender(() => this.host.nativeElement.querySelector<HTMLElement>('.store-header-search button')?.focus(), { injector: this.injector });
    });
  }

  protected readonly links = computed<SaSiteHeaderLink[]>(() => {
    const items = settingItems(this.section(), 'links').filter((item) => item['label']?.trim());
    const href = (value: string): string => (value === '/' || value.startsWith('#') ? '/home' : value);
    const current = this.preview() ? this.previewPath() : this.currentUrl();
    const selected = items.findIndex((item) => isStoreLinkActive(href(item['href'] ?? ''), current));
    return items
      .filter((item) => item['href'])
      .map((item) => ({
        label: item['label'] ?? '',
        href: href(item['href'] ?? ''),
        active: items.indexOf(item) === selected,
      }));
  });

  protected readonly actions = computed<SaSiteHeaderAction[]>(() => {
    const { theme, mode } = this.look();
    const settings = this.section().settings;
    // El preview del backoffice es la tienda vista por quien aún no ha comprado: sin número.
    const units = this.preview() ? 0 : this.cartCount();
    const count = units > MAX_BADGE ? `${MAX_BADGE}+` : units || undefined;
    const actions: SaSiteHeaderAction[] = HEADER_ACTIONS.filter((action) => settings[action.setting] === true).map((action) => (action.id === CART_ACTION ? { ...action, count } : action));
    if (!theme.visitorSwitch) return actions;
    const toggle = (shown: StoreMode): SaSiteHeaderAction => ({ id: MODE_ACTION, icon: shown === 'dark' ? 'Sun' : 'Moon', label: shown === 'dark' ? 'Modo claro' : 'Modo oscuro' });
    // El HTML del servidor no sabe el modo del visitante: lleva los dos y el CSS deja el suyo. Con la app en marcha (y en la
    // vista previa) es un solo botón, el mismo al pulsarlo, así que no se pierde el foco.
    if (this.preview() || this.running()) return [toggle(mode), ...actions];
    return [{ ...toggle('light'), id: `${MODE_ACTION}-light`, only: 'light' }, { ...toggle('dark'), id: `${MODE_ACTION}-dark`, only: 'dark' }, ...actions];
  });

  protected readonly brandFont = computed(() => brandFontOf([this.section()]));

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected onAction(action: SaSiteHeaderAction): void {
    if (action.id === 'search') {
      this.openSearch();
      return;
    }
    if (action.id.startsWith(MODE_ACTION)) this.modeChange.emit(this.look().mode === 'dark' ? 'light' : 'dark');
    else if (action.id === 'account' || action.id === CART_ACTION) this.open(action.id);
  }

  protected openSearch(): void {
    this.openingSearch = true;
    this.searchOpen.set(true);
  }

  protected onSearchFocusIn(): void {
    this.openingSearch = false;
  }

  /** Cierra el buscador y borra lo escrito; con `refocus` (Escape), el foco vuelve al botón. */
  protected closeSearch(refocus = false): void {
    if (!this.searchOpen()) return;
    this.searchControl.setValue('');
    this.searchOpen.set(false);
    this.refocusSearch.set(refocus);
  }

  /** Escape cierra el campo; si el popover estaba abierto, ese Escape solo cierra el popover (`sa-search` lo marca con `preventDefault`). */
  protected onSearchEscape(event: Event): void {
    if (!event.defaultPrevented) this.closeSearch(true);
  }

  /** Al salir del buscador vacío, se cierra; con algo escrito se queda abierto. */
  protected onSearchFocusOut(event: FocusEvent): void {
    const search = event.currentTarget as HTMLElement;
    if (this.openingSearch || search.contains(event.relatedTarget as Node | null) || this.searchControl.value) return;
    this.closeSearch();
  }

  private readonly productLink = inject(STORE_PRODUCT_LINK, { optional: true });

  protected onResult(result: SaSearchResult): void {
    this.closeSearch();
    // Un producto abre su ficha, en la tienda y en la vista previa.
    const garment = /^\/product\/(.+)$/.exec(result.link ?? '')?.[1];
    if (garment && this.productLink) return this.productLink.open(garment);
    if (!this.preview() && result.link && this.router) void this.router.navigateByUrl(result.link);
  }
}
