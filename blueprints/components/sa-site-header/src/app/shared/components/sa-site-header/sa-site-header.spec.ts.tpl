import { Component, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { By } from '@angular/platform-browser';
import { SaTooltip } from '../sa-tooltip/sa-tooltip.directive';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import {
  PILL_SCROLL_DISTANCE,
  SaSiteHeader,
  pillProgress,
  type SaSiteHeaderAction,
  type SaSiteHeaderMode,
  type SaSiteHeaderNavigation,
} from './sa-site-header';

@Component({
  imports: [SaSiteHeader],
  template: `
    <div class="scroller" style="overflow-y: auto; height: 200px">
      <sa-site-header
        [brand]="brand()"
        [logoUrl]="logo()"
        [links]="links()"
        [actions]="actions"
        [actionsInMenu]="mobileActions()"
        [mobileMenuActionIds]="menuActionIds()"
        [mode]="mode()"
        (navigate)="onNavigate($event)"
        (actionClick)="clicked.push($event.id)"
      />
    </div>
    <p id="outside"></p>
  `,
})
class Host {
  readonly mode = signal<SaSiteHeaderMode>('pill');
  readonly brand = signal('Tienda');
  readonly logo = signal<string | undefined>(undefined);
  readonly links = signal([
    { label: 'Novedades', href: '/novedades', active: true },
    { label: 'Nosotros', href: '/nosotros' },
  ]);
  readonly actions: SaSiteHeaderAction[] = [
    { id: 'search', icon: 'Search', label: 'Buscar' },
    { id: 'mode', icon: 'Moon', label: 'Ver en oscuro' },
    { id: 'account', icon: 'User', label: 'Tu cuenta' },
    { id: 'cart', icon: 'ShoppingCart', label: 'Carrito', count: 2 },
  ];
  readonly mobileActions = signal(false);
  readonly menuActionIds = signal<string[]>([]);
  readonly clicked: string[] = [];
  readonly visited: string[] = [];

  onNavigate({ href, event }: SaSiteHeaderNavigation): void {
    event.preventDefault();
    this.visited.push(href);
  }
}

describe('SaSiteHeader', () => {
  it('mantiene centradas las acciones del menú, con una sola línea sobre ellas', () => {
    TestBed.createComponent(SaSiteHeader).detectChanges();
    const css = Array.from(document.querySelectorAll('style')).map((style) => style.textContent ?? '').join('\n');
    const rules = (selector: RegExp): string => css.split('}').filter((rule: string) => selector.test(rule.split('{')[0] ?? '')).join('}');
    const action = rules(/\.sa-site-header-menu-action(\[[^\]]*\])?\.sa-btn(\[[^\]]*\])?\s*$/);
    expect(action).toMatch(/justify-content:\s*center/);
    expect(action).not.toContain('flex-start');
    expect(rules(/\.sa-site-header-menu-actions(\[[^\]]*\])?\s*$/)).not.toContain('border-top');
  });

  let fixture: ComponentFixture<Host>;

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const query = <T extends HTMLElement>(selector: string): T =>
    element().querySelector<T>(selector) as T;
  const bar = (): HTMLElement => query('header.sa-site-header');
  const progress = (): number =>
    Number(query('sa-site-header').style.getPropertyValue('--sa-site-header-progress'));
  const scrollTo = async (top: number): Promise<void> => {
    const scroller = query('.scroller');
    // El frame se avanza a mano (los timers falsos van antes del scroll, que es cuando se pide el frame): esperar el
    // requestAnimationFrame real de jsdom caducaba en CI.
    vi.useFakeTimers({ toFake: ['requestAnimationFrame', 'cancelAnimationFrame'] });
    try {
      Object.defineProperty(scroller, 'scrollTop', { configurable: true, value: top });
      scroller.dispatchEvent(new Event('scroll'));
      await vi.advanceTimersByTimeAsync(50);
    } finally {
      vi.useRealTimers();
    }
    await fixture.whenStable();
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [Host] }).compileComponents();
    fixture = TestBed.createComponent(Host);
    document.body.appendChild(fixture.nativeElement as HTMLElement);
    await fixture.whenStable();
  });

  it('dibuja la marca, los enlaces con la página actual marcada y las acciones con sus nombres', () => {
    expect(query('.sa-site-header-brand').textContent?.trim()).toBe('Tienda');
    const links = Array.from(
      element().querySelectorAll<HTMLAnchorElement>('.sa-site-header-nav a'),
    );
    expect(
      links.map((link) => [
        link.textContent?.trim(),
        link.getAttribute('href'),
        link.getAttribute('aria-current'),
      ]),
    ).toEqual([
      ['Novedades', '/novedades', 'page'],
      ['Nosotros', '/nosotros', null],
    ]);
    expect(
      Array.from(element().querySelectorAll('.sa-site-header-action')).map((action) =>
        action.getAttribute('aria-label'),
      ),
    ).toEqual(['Buscar', 'Ver en oscuro', 'Tu cuenta', 'Carrito (2)', 'Abrir menú']);
    expect(
      element().querySelectorAll('.sa-site-header-actions sa-button .sa-site-header-action'),
    ).toHaveLength(5);
    expect(
      element().querySelectorAll('.sa-site-header-nav sa-button a.sa-site-header-link'),
    ).toHaveLength(2);
    // La marca va dentro de su hueco: mide solo su logo y su nombre, y solo ahí responde al puntero.
    expect(element().querySelector('header > .sa-site-header-start > a.sa-site-header-brand')).not.toBeNull();
    const cart = query<HTMLButtonElement>('button[aria-label="Carrito (2)"]');
    const badge = query<HTMLElement>('.sa-site-header-count');
    expect(cart.contains(badge)).toBe(false);
    expect(cart.closest('.sa-site-header-action-wrap')?.contains(badge)).toBe(true);
  });

  it('nombra cada acción en un globo al pasar el puntero, incluido el número', () => {
    const tips = fixture.debugElement
      .queryAll(By.directive(SaTooltip))
      .filter((node) => (node.nativeElement as HTMLElement).closest('.sa-site-header-actions'))
      .map((node) => node.injector.get(SaTooltip).content())
        // El botón de solo icono trae la suya vacía cuando quien lo usa ya puso una.
        .filter(Boolean);
    expect(tips).toEqual(['Buscar', 'Ver en oscuro', 'Tu cuenta', 'Carrito (2)', 'Abrir menú']);
  });

  // Con su forma declarada, el hueco está antes de que llegue; el tamaño que se ve lo sigue poniendo el CSS.
  it('reserva sitio para el logotipo mientras llega', async () => {
    fixture.componentInstance.logo.set('/logo.svg');
    await fixture.whenStable();
    const logo = query('.sa-site-header-logo');
    expect([logo.getAttribute('width'), logo.getAttribute('height')]).toEqual(['64', '64']);
  });

  it('muestra el nombre junto al logotipo, y un lector de pantalla lo lee una sola vez', async () => {
    fixture.componentInstance.logo.set('/logo.svg');
    await fixture.whenStable();
    expect(query('.sa-site-header-logo').getAttribute('alt')).toBe('');
    expect(query('.sa-site-header-brand').textContent?.trim()).toBe('Tienda');
  });

  it('muestra solo el logotipo sin nombre, y el enlace sigue teniendo uno', async () => {
    fixture.componentInstance.logo.set('/logo.svg');
    fixture.componentInstance.brand.set(' ');
    await fixture.whenStable();
    expect(query('.sa-site-header-logo').getAttribute('alt')).toBe('Inicio');
    expect(query('.sa-site-header-name')).toBeNull();

    fixture.componentInstance.logo.set(undefined);
    await fixture.whenStable();
    expect(query('.sa-site-header-brand').textContent?.trim()).toBe('Inicio');
  });

  it('se vuelve píldora al desplazar su contenedor, y vuelve arriba del todo', async () => {
    expect(bar().classList.contains('sa-site-header-pill')).toBe(true);
    expect(progress()).toBe(0);
    await scrollTo(PILL_SCROLL_DISTANCE);
    expect(progress()).toBe(1);
    expect(bar().classList.contains('is-scrolled')).toBe(true);
    await scrollTo(0);
    expect(progress()).toBe(0);
    expect(bar().classList.contains('is-scrolled')).toBe(false);
  });

  it('en `fixed` conserva su forma y solo cambia el fondo', async () => {
    fixture.componentInstance.mode.set('fixed');
    await scrollTo(400);
    expect(bar().classList.contains('sa-site-header-pill')).toBe(false);
    expect(bar().classList.contains('is-scrolled')).toBe(true);
  });

  it('suaviza la entrada y salida de la píldora y nunca se sale de 0 a 1', () => {
    expect(pillProgress(-50)).toBe(0);
    expect(pillProgress(PILL_SCROLL_DISTANCE / 2)).toBeCloseTo(0.5);
    expect(pillProgress(PILL_SCROLL_DISTANCE * 3)).toBe(1);
  });

  it('abre el menú desde su botón y lo cierra con Escape, con un clic fuera o con un enlace', async () => {
    const button = query<HTMLButtonElement>('.sa-site-header-menu-button');
    const isOpen = (): boolean =>
      button.getAttribute('aria-expanded') === 'true' &&
      !query('.sa-site-header-menu').hasAttribute('inert');
    const open = async (): Promise<void> => {
      button.click();
      await fixture.whenStable();
      expect(isOpen()).toBe(true);
    };
    expect(isOpen()).toBe(false);

    await open();
    query('.sa-site-header-menu a').dispatchEvent(
      new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }),
    );
    await fixture.whenStable();
    expect(isOpen()).toBe(false);
    expect(document.activeElement).toBe(button);

    await open();
    query('#outside').dispatchEvent(new Event('pointerdown', { bubbles: true }));
    await fixture.whenStable();
    expect(isOpen()).toBe(false);

    await open();
    query<HTMLAnchorElement>('.sa-site-header-menu a').click();
    await fixture.whenStable();
    expect(isOpen()).toBe(false);
    expect(fixture.componentInstance.visited).toEqual(['/novedades']);
  });

  it('deja el carrito en la barra y pone como filas del menú solo las acciones elegidas', async () => {
    fixture.componentInstance.mobileActions.set(true);
    fixture.componentInstance.menuActionIds.set(['account']);
    await fixture.whenStable();
    const mobileActions = query('.sa-site-header-menu .sa-site-header-menu-actions');
    expect(mobileActions.textContent).not.toContain('Ver en oscuro');
    expect(mobileActions.textContent).toContain('Tu cuenta');
    expect(mobileActions.textContent).not.toContain('Carrito');
    expect(element().querySelector('.sa-site-header-actions button[aria-label="Carrito (2)"]')).not.toBeNull();
    expect(element().querySelector('.sa-site-header-actions button[aria-label="Ver en oscuro"]')).not.toBeNull();
    expect(element().querySelector('.sa-site-header-nav .sa-site-header-menu-actions')).toBeNull();

    const styles = Array.from(document.querySelectorAll('style'))
      .map((style) => style.textContent ?? '')
      .join('\n');
    expect(styles).toContain('.sa-site-header-menu-actions > sa-button');
    expect(styles).toContain('width: 100%');
  });

  it('cierra el menú tras pulsar una de sus acciones', async () => {
    fixture.componentInstance.mobileActions.set(true);
    fixture.componentInstance.menuActionIds.set(['account']);
    await fixture.whenStable();
    const button = query<HTMLButtonElement>('.sa-site-header-menu-button');
    button.click();
    await fixture.whenStable();
    query<HTMLButtonElement>('.sa-site-header-menu-actions button').click();
    await fixture.whenStable();
    expect(button.getAttribute('aria-expanded')).toBe('false');
    expect(fixture.componentInstance.clicked).toEqual(['account']);
  });

  it('dice qué acción se pulsó', () => {
    query<HTMLButtonElement>('button[aria-label="Buscar"]').click();
    expect(fixture.componentInstance.clicked).toEqual(['search']);
  });

  it('no tiene navegación ni botón de menú sin enlaces', async () => {
    fixture.componentInstance.links.set([]);
    await fixture.whenStable();
    expect(element().querySelector('nav')).toBeNull();
    expect(element().querySelector('.sa-site-header-menu-button')).toBeNull();
  });
});
