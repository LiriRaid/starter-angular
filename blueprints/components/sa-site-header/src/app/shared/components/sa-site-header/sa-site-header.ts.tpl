import {
  ChangeDetectionStrategy,
  Component,
  DestroyRef,
  ElementRef,
  ViewEncapsulation,
  afterNextRender,
  inject,
  input,
  output,
  signal,
} from '@angular/core';

import { SaButton } from '../sa-button/sa-button';
import { SaTooltip } from '../sa-tooltip/sa-tooltip.directive';

/** `pill`: al bajar se separa de los bordes y se convierte en una pastilla, siempre a lo ancho. `fixed`: se queda arriba, de borde a borde. */
export type SaSiteHeaderMode = 'pill' | 'fixed';

export interface SaSiteHeaderLink {
  readonly label: string;
  readonly href: string;
  /** La página en la que se está. */
  readonly active?: boolean;
}

/** Un botón de la derecha: el buscador, la cuenta, el carrito. */
export interface SaSiteHeaderAction {
  readonly id: string;
  readonly icon: string;
  readonly label: string;
  /** Un número sobre el icono (los productos del carrito); sin él, o en cero, no se dibuja. */
  readonly count?: number | string;
  /** Solo se ve en ese modo de `<html>`: quien dibuja en el servidor no sabe cuál está puesto y manda los dos. */
  readonly only?: 'light' | 'dark';
}

export interface SaSiteHeaderNavigation {
  readonly href: string;
  readonly event: MouseEvent;
}

/** Los píxeles de scroll en los que la pastilla termina de formarse. */
export const PILL_SCROLL_DISTANCE = 220;

/** Cuánto de la pastilla se ve, de 0 a 1: arranca y termina suave, como una onda. */
export function pillProgress(scrollTop: number): number {
  const linear = Math.min(1, Math.max(0, scrollTop / PILL_SCROLL_DISTANCE));
  return 0.5 - 0.5 * Math.cos(Math.PI * linear);
}

let nextSiteHeaderId = 0;

/**
 * El header de un sitio público (una tienda, una landing): la marca, los enlaces y los botones de la derecha, fijo arriba
 * del contenedor que hace scroll. Al bajar, el fondo se vuelve translúcido; en `pill`, además, se forma la pastilla a la
 * par del scroll. En un contenedor estrecho (menos de 40rem) los enlaces pasan a un menú desplegable.
 *
 * Los enlaces son `<a href>`: quien use el router atiende `navigate` y cancela el evento. Los colores salen de los tokens
 * de la aplicación y se cambian con `--sa-site-header-bg`, `--sa-site-header-text`, `--sa-site-header-muted`,
 * `--sa-site-header-border`, `--sa-site-header-accent` y `--sa-site-header-icon` (los iconos, del color del texto); el
 * alto, con `--sa-site-header-height`; los tamaños, con `--sa-site-header-brand-size`, `--sa-site-header-link-size` y
 * `--sa-site-header-action-size`. Lo que se le proyecta va primero entre los botones de la derecha (un `sa-search`).
 */
@Component({
  selector: 'sa-site-header',
  standalone: true,
  imports: [SaButton, SaTooltip],
  templateUrl: './sa-site-header.html',
  styleUrls: ['./sa-site-header.css', './sa-site-header-menu.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
  encapsulation: ViewEncapsulation.None,
  host: {
    class: 'sa-site-header-host',
    '(document:pointerdown)': 'onOutsidePointer($event)',
    '(keydown.escape)': 'closeMenu(true)',
  },
})
export class SaSiteHeader {
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);

  /** El nombre del sitio. Con `logoUrl` sale a su lado; vacío, queda solo el logo. */
  readonly brand = input('');
  readonly logoUrl = input<string | undefined>(undefined);
  readonly homeHref = input('/');
  readonly links = input<readonly SaSiteHeaderLink[]>([]);
  readonly actions = input<readonly SaSiteHeaderAction[]>([]);
  readonly actionsInMenu = input(false);
  /** Acciones que se mantienen en la barra de escritorio y pasan al menú en contenedores móviles. */
  readonly mobileMenuActionIds = input<readonly string[]>([]);
  readonly mode = input<SaSiteHeaderMode>('pill');
  /** El nombre accesible de la navegación. */
  readonly ariaLabel = input('Navegación principal');

  /** Se pulsó la marca o un enlace, antes de que el navegador lo siga. */
  readonly navigate = output<SaSiteHeaderNavigation>();
  readonly actionClick = output<SaSiteHeaderAction>();

  readonly scrolled = signal(false);
  readonly menuOpen = signal(false);
  protected readonly menuId = `sa-site-header-menu-${nextSiteHeaderId++}`;

  constructor() {
    const destroyRef = inject(DestroyRef);
    afterNextRender(() => destroyRef.onDestroy(this.followScroll()));
  }

  onNavigate(href: string, event: MouseEvent): void {
    this.navigate.emit({ href, event });
    this.closeMenu();
  }

  onMenuAction(action: SaSiteHeaderAction): void {
    this.actionClick.emit(action);
    this.closeMenu();
  }
  closeMenu(refocus = false): void {
    if (!this.menuOpen()) return;
    this.menuOpen.set(false);
    if (refocus)
      this.host.nativeElement.querySelector<HTMLElement>('.sa-site-header-menu-button')?.focus();
  }

  protected onOutsidePointer(event: Event): void {
    if (!this.host.nativeElement.contains(event.target as Node)) this.closeMenu();
  }

  /** Sigue el scroll del contenedor más cercano que lo haga, o el de la página. Devuelve cómo dejar de seguirlo. */
  private followScroll(): () => void {
    const host = this.host.nativeElement;
    const view = host.ownerDocument.defaultView;
    if (!view) return () => undefined;
    const container = scrollContainer(host);
    const source: HTMLElement | Window = container ?? view;
    const reducedMotion = view.matchMedia?.('(prefers-reduced-motion: reduce)');
    let frame = 0;

    const apply = (): void => {
      frame = 0;
      const top = container ? container.scrollTop : view.scrollY;
      this.scrolled.set(top > 0);
      const progress = reducedMotion?.matches ? Number(top > 0) : pillProgress(top);
      host.style.setProperty('--sa-site-header-progress', progress.toFixed(4));
    };
    const onScroll = (): void => {
      frame ||= view.requestAnimationFrame(apply);
    };

    apply();
    source.addEventListener('scroll', onScroll, { passive: true });
    return () => {
      source.removeEventListener('scroll', onScroll);
      view.cancelAnimationFrame(frame);
    };
  }
}

function scrollContainer(element: HTMLElement): HTMLElement | null {
  const { body, documentElement } = element.ownerDocument;
  for (
    let parent = element.parentElement;
    parent && parent !== body && parent !== documentElement;
    parent = parent.parentElement
  ) {
    if (/(auto|scroll)/.test(getComputedStyle(parent).overflowY)) return parent;
  }
  return null;
}
