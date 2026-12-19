import { ChangeDetectionStrategy, Component, ElementRef, Injector, ViewEncapsulation, afterNextRender, computed, effect, inject, input, output, signal, viewChild } from '@angular/core';
import { FormControl } from '@angular/forms';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { NavigationEnd, Router } from '@angular/router';

import type { StoreSection } from '@core/store-design/store-design';
import { FACTORY_STORE_LOOK, type StoreLook, type StoreMode } from '@core/store-design/store-theme';
import { SaSearch, SaSiteHeader, type SaSearchResult, type SaSiteHeaderAction, type SaSiteHeaderLink } from '@shared/components';
import { settingItems, settingNumber, settingText } from './section-content';
import { STORE_SEARCH_SOURCE } from './store-search';

/** Los botones del header, cada uno con el ajuste que lo muestra; el carrito lleva un número de muestra. */
const HEADER_ACTIONS: readonly (SaSiteHeaderAction & { readonly setting: string })[] = [
  { setting: 'showAccount', id: 'account', icon: 'User', label: 'Tu cuenta' },
  { setting: 'showCart', id: 'cart', icon: 'ShoppingCart', label: 'Carrito', count: 2 },
];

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
    <sa-site-header
      class="store-header"
      [brand]="text('brand')"
      [logoUrl]="text('logoUrl') || undefined"
      [links]="links()"
      [actions]="actions()"
      [mode]="text('mode') === 'fixed' ? 'fixed' : 'pill'"
      ariaLabel="Navegación de la tienda"
      (actionClick)="onAction($event)"
    >
      @if (section().settings['showSearch'] === true) {
        <sa-search
          class="store-header-search"
          [control]="searchControl"
          [mode]="searchOpen() ? 'input' : 'collapsed'"
          [widthRem]="searchWidth()"
          placeholder="Buscar productos"
          [source]="searchSource"
          resultsLabel="Productos"
          (collapsedSearchClick)="openSearch()"
          (resultSelect)="onResult($event)"
          (keydown.escape)="onSearchEscape($event)"
          (focusin)="onSearchFocusIn()"
          (focusout)="onSearchFocusOut($event)"
        />
      }
    </sa-site-header>
  `,
  styles: `
    /* «sa-site-header.store-header» pesa más que «.sa-site-header-host», que llega después y pone los de la aplicación. */
    sa-site-header.store-header {
      --sa-site-header-bg: var(--store-bg);
      --sa-site-header-text: var(--store-text);
      --sa-site-header-muted: var(--store-muted);
      --sa-site-header-border: var(--store-border);
      --sa-site-header-accent: var(--store-primary);
      --sa-site-header-on-accent: var(--store-on-primary);
      --sa-site-header-brand-size: var(--store-brand-size, var(--font-size-body-1));
      --sa-site-header-link-size: var(--store-links-size, var(--font-size-caption-1));
      --sa-site-header-action-size: var(--store-button-height, 2.25rem);
    }

    /* El buscador, el campo y su popover con los colores de la tienda, no con los de la aplicación. */
    sa-site-header.store-header .store-header-search {
      --sa-search-height: var(--sa-site-header-action-size);
      --sa-search-radius: 999px;
      --sa-search-panel-radius: var(--radius-2xl);
      --app-search-input-bg: transparent;
      --app-search-input-border: var(--store-control-accent);
      --app-search-input-text: var(--store-text);
      --app-placeholder-color: var(--store-subtle);
      --app-action-icon-color: var(--store-muted);
      --app-control-focus-ring: color-mix(in srgb, var(--store-control-accent) 60%, transparent);
      --app-panel-bg: var(--store-card);
      --app-border-color: var(--store-border);
      --app-text-color: var(--store-text);
      --app-text-muted: var(--store-muted);
      --app-text-subtle: var(--store-subtle);
      --app-text-primary: var(--store-primary);
      --app-sidebar-hover-bg: var(--store-soft);
    }

    sa-site-header.store-header .store-header-search.sa-search--input {
      width: min(var(--sa-search-width, 16rem), 45cqi);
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
  readonly section = input.required<StoreSection>();
  protected searchWidth(): number {
    return settingNumber(this.section(), 'searchWidth', 16);
  }
  /** El modo que se ve decide el icono del botón que lo cambia. */
  readonly look = input<StoreLook>(FACTORY_STORE_LOOK);
  /** En la vista previa un resultado del buscador no lleva a ningún lado. */
  readonly preview = input(false);

  /** Se pulsó el botón que cambia entre claro y oscuro: trae el modo al que se pasa. */
  readonly modeChange = output<StoreMode>();

  protected readonly searchSource = inject(STORE_SEARCH_SOURCE);
  protected readonly searchControl = new FormControl<string | null>('');
  /** El campo del buscador está abierto. */
  protected readonly searchOpen = signal(false);
  private openingSearch = false;

  private readonly router = inject(Router, { optional: true });
  private readonly currentUrl = signal(this.router?.url ?? '/');
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);
  private readonly injector = inject(Injector);
  private readonly search = viewChild(SaSearch);
  /** Se cerró con Escape: cuando vuelva a ser botón, el foco va a él. */
  private readonly refocusSearch = signal(false);

  constructor() {
    this.router?.events.pipe(takeUntilDestroyed()).subscribe((event) => {
      if (event instanceof NavigationEnd) this.currentUrl.set(event.urlAfterRedirects);
    });
    effect(() => {
      if (!this.refocusSearch() || !this.search()?.renderCollapsed()) return;
      this.refocusSearch.set(false);
      afterNextRender(() => this.host.nativeElement.querySelector<HTMLElement>('.store-header-search button')?.focus(), { injector: this.injector });
    });
  }

  protected readonly links = computed<SaSiteHeaderLink[]>(() =>
    settingItems(this.section(), 'links')
      .filter((item) => item['label']?.trim())
      .map((item) => ({ label: item['label'] ?? '', href: item['href'] || '#', active: isStoreLinkActive(item['href'] || '#', this.preview() ? '/' : this.currentUrl()) })),
  );

  protected readonly actions = computed<SaSiteHeaderAction[]>(() => {
    const { theme, mode } = this.look();
    const settings = this.section().settings;
    const actions: SaSiteHeaderAction[] = HEADER_ACTIONS.filter((action) => settings[action.setting] === true);
    if (!theme.visitorSwitch) return actions;
    return [{ id: MODE_ACTION, icon: mode === 'dark' ? 'Sun' : 'Moon', label: mode === 'dark' ? 'Ver en claro' : 'Ver en oscuro' }, ...actions];
  });

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected onAction(action: SaSiteHeaderAction): void {
    if (action.id === MODE_ACTION) this.modeChange.emit(this.look().mode === 'dark' ? 'light' : 'dark');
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

  protected onResult(result: SaSearchResult): void {
    this.closeSearch();
    if (!this.preview() && result.link && this.router) void this.router.navigateByUrl(result.link);
  }
}
