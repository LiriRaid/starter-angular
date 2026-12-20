import { Component, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { beforeEach, describe, expect, it } from 'vitest';
import { PILL_SCROLL_DISTANCE, SaSiteHeader, pillProgress, type SaSiteHeaderAction, type SaSiteHeaderMode, type SaSiteHeaderNavigation } from './sa-site-header';

@Component({
  imports: [SaSiteHeader],
  template: `
    <div class="scroller" style="overflow-y: auto; height: 200px">
      <sa-site-header [brand]="brand()" [logoUrl]="logo()" [links]="links()" [actions]="actions" [mode]="mode()" (navigate)="onNavigate($event)" (actionClick)="clicked.push($event.id)" />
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
    { id: 'cart', icon: 'ShoppingCart', label: 'Carrito', count: 2 },
  ];
  readonly clicked: string[] = [];
  readonly visited: string[] = [];

  onNavigate({ href, event }: SaSiteHeaderNavigation): void {
    event.preventDefault();
    this.visited.push(href);
  }
}

describe('SaSiteHeader', () => {
  let fixture: ComponentFixture<Host>;

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const query = <T extends HTMLElement>(selector: string): T => element().querySelector<T>(selector) as T;
  const bar = (): HTMLElement => query('header.sa-site-header');
  const progress = (): number => Number(query('sa-site-header').style.getPropertyValue('--sa-site-header-progress'));
  const scrollTo = async (top: number): Promise<void> => {
    const scroller = query('.scroller');
    Object.defineProperty(scroller, 'scrollTop', { configurable: true, value: top });
    scroller.dispatchEvent(new Event('scroll'));
    await new Promise((resolve) => requestAnimationFrame(() => resolve(undefined)));
    await fixture.whenStable();
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [Host] }).compileComponents();
    fixture = TestBed.createComponent(Host);
    document.body.appendChild(fixture.nativeElement as HTMLElement);
    await fixture.whenStable();
  });

  it('draws the brand, the links with the current page marked, and the actions with their names', () => {
    expect(query('.sa-site-header-brand').textContent?.trim()).toBe('Tienda');
    const links = Array.from(element().querySelectorAll<HTMLAnchorElement>('.sa-site-header-nav a'));
    expect(links.map((link) => [link.textContent?.trim(), link.getAttribute('href'), link.getAttribute('aria-current')])).toEqual([
      ['Novedades', '/novedades', 'page'],
      ['Nosotros', '/nosotros', null],
    ]);
    expect(Array.from(element().querySelectorAll('.sa-site-header-action')).map((action) => action.getAttribute('aria-label'))).toEqual(['Buscar', 'Carrito (2)', 'Abrir menú']);
    expect(element().querySelectorAll('.sa-site-header-actions sa-button .sa-site-header-action')).toHaveLength(3);
    expect(element().querySelectorAll('.sa-site-header-nav sa-button a.sa-site-header-link')).toHaveLength(2);
    expect(element().querySelector('header > a.sa-site-header-brand')).not.toBeNull();
    const cart = query<HTMLButtonElement>('button[aria-label="Carrito (2)"]');
    const badge = query<HTMLElement>('.sa-site-header-count');
    expect(cart.contains(badge)).toBe(false);
    expect(cart.closest('.sa-site-header-action-wrap')?.contains(badge)).toBe(true);
  });

  it('shows the name next to the logo, and a screen reader reads it once', async () => {
    fixture.componentInstance.logo.set('/logo.svg');
    await fixture.whenStable();
    expect(query('.sa-site-header-logo').getAttribute('alt')).toBe('');
    expect(query('.sa-site-header-brand').textContent?.trim()).toBe('Tienda');
  });

  it('shows only the logo without a name, and the link still has one', async () => {
    fixture.componentInstance.logo.set('/logo.svg');
    fixture.componentInstance.brand.set(' ');
    await fixture.whenStable();
    expect(query('.sa-site-header-logo').getAttribute('alt')).toBe('Inicio');
    expect(query('.sa-site-header-name')).toBeNull();

    fixture.componentInstance.logo.set(undefined);
    await fixture.whenStable();
    expect(query('.sa-site-header-brand').textContent?.trim()).toBe('Inicio');
  });

  it('becomes a pill as its container scrolls, and goes back at the top', async () => {
    expect(bar().classList.contains('sa-site-header-pill')).toBe(true);
    expect(progress()).toBe(0);
    await scrollTo(PILL_SCROLL_DISTANCE);
    expect(progress()).toBe(1);
    expect(bar().classList.contains('is-scrolled')).toBe(true);
    await scrollTo(0);
    expect(progress()).toBe(0);
    expect(bar().classList.contains('is-scrolled')).toBe(false);
  });

  it('in `fixed` it keeps its shape and only its background changes', async () => {
    fixture.componentInstance.mode.set('fixed');
    await scrollTo(400);
    expect(bar().classList.contains('sa-site-header-pill')).toBe(false);
    expect(bar().classList.contains('is-scrolled')).toBe(true);
  });

  it('eases the pill in and out and never leaves 0 to 1', () => {
    expect(pillProgress(-50)).toBe(0);
    expect(pillProgress(PILL_SCROLL_DISTANCE / 2)).toBeCloseTo(0.5);
    expect(pillProgress(PILL_SCROLL_DISTANCE * 3)).toBe(1);
  });

  it('opens the menu from its button and closes it with Escape, outside of it or with a link', async () => {
    const button = query<HTMLButtonElement>('.sa-site-header-menu-button');
    const isOpen = (): boolean => button.getAttribute('aria-expanded') === 'true' && !query('.sa-site-header-menu').hasAttribute('inert');
    const open = async (): Promise<void> => {
      button.click();
      await fixture.whenStable();
      expect(isOpen()).toBe(true);
    };
    expect(isOpen()).toBe(false);

    await open();
    query('.sa-site-header-menu a').dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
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

  it('tells which action was pressed', () => {
    query<HTMLButtonElement>('button[aria-label="Buscar"]').click();
    expect(fixture.componentInstance.clicked).toEqual(['search']);
  });

  it('has no navigation nor menu button without links', async () => {
    fixture.componentInstance.links.set([]);
    await fixture.whenStable();
    expect(element().querySelector('nav')).toBeNull();
    expect(element().querySelector('.sa-site-header-menu-button')).toBeNull();
  });
});
