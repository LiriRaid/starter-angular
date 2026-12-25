import { TestBed } from '@angular/core/testing';
import { By } from '@angular/platform-browser';

import { createSection } from '@shared/store-design/store-design';
import { STORE_HEADER_OPEN } from './store-header-open';
import { StoreHeaderSection, isStoreLinkActive } from './store-header-section';
import { SaSearch } from '@shared/components';

describe('StoreHeaderSection', () => {
  it('marks only Inicio when preview links share the same target', async () => {
    await TestBed.configureTestingModule({ imports: [StoreHeaderSection] }).compileComponents();
    const fixture = TestBed.createComponent(StoreHeaderSection);
    const header = createSection('header', 'header');
    fixture.componentRef.setInput('section', {
      ...header,
      settings: {
        ...header.settings,
        links: [
          { label: 'Inicio', href: '#home' },
          { label: 'Novedades', href: '#home' },
        ],
      },
    });
    fixture.componentRef.setInput('preview', true);
    await fixture.whenStable();
    const active = fixture.nativeElement.querySelectorAll('.sa-site-header-nav a[aria-current="page"]');
    expect(active.length).toBe(1);
    expect(active[0]?.textContent).toContain('Inicio');
    fixture.destroy();
  });

  it('writes the name of the store with the font chosen in the section, Cinzel when none was chosen', async () => {
    await TestBed.configureTestingModule({ imports: [StoreHeaderSection] }).compileComponents();
    const fixture = TestBed.createComponent(StoreHeaderSection);
    const header = createSection('header', 'header');
    expect(header.settings['brandFont']).toBe('cinzel');
    const font = async (brandFont: string | undefined) => {
      fixture.componentRef.setInput('section', { ...header, settings: { ...header.settings, brandFont } });
      await fixture.whenStable();
      return (fixture.nativeElement as HTMLElement).querySelector<HTMLElement>('sa-site-header')!.style.getPropertyValue('--sa-site-header-brand-font');
    };
    expect(await font('playfair')).toContain('Store Playfair');
    expect(await font(undefined)).toContain('Store Cinzel');
    expect(await font('inter')).toBe('');
    const styles = Array.from(document.querySelectorAll('style'), (style) => style.textContent ?? '').join('\n');
    expect(styles.match(/@font-face/g)?.length).toBeGreaterThanOrEqual(4);
    expect(styles).toContain('font-family: var(--sa-site-header-brand-font, inherit)');
    fixture.destroy();
  });

  it('keeps the search border and focus ring neutral', async () => {
    await TestBed.configureTestingModule({ imports: [StoreHeaderSection] }).compileComponents();
    const fixture = TestBed.createComponent(StoreHeaderSection);
    fixture.componentRef.setInput('section', createSection('header', 'header'));
    await fixture.whenStable();
    const styles = Array.from(document.querySelectorAll('style'))
      .map((style) => style.textContent ?? '')
      .join('\n');
    expect(styles).toContain('--app-search-input-border: var(--store-control-border)');
    expect(styles).toContain('--app-control-focus-ring: color-mix(in srgb, var(--store-control-border) 60%, transparent)');
    fixture.destroy();
  });

  it('supplies the contrast colour of the chosen primary to the header badge', async () => {
    await TestBed.configureTestingModule({ imports: [StoreHeaderSection] }).compileComponents();
    const fixture = TestBed.createComponent(StoreHeaderSection);
    fixture.componentRef.setInput('section', createSection('header', 'header'));
    await fixture.whenStable();
    const styles = Array.from(document.querySelectorAll('style'))
      .map((style) => style.textContent ?? '')
      .join('\n');
    expect(styles).toContain('--sa-site-header-on-accent: var(--store-on-primary)');
    fixture.destroy();
  });
  it('shows the cart without a made-up number: the administrator has no cart', async () => {
    await TestBed.configureTestingModule({ imports: [StoreHeaderSection] }).compileComponents();
    const fixture = TestBed.createComponent(StoreHeaderSection);
    const header = createSection('header', 'header');
    fixture.componentRef.setInput('section', { ...header, settings: { ...header.settings, showCart: true } });
    fixture.componentRef.setInput('preview', true);
    await fixture.whenStable();
    expect(fixture.nativeElement.querySelector('.sa-site-header-actions button[aria-label="Carrito"]')).not.toBeNull();
    expect(fixture.nativeElement.querySelector('.sa-site-header-count')).toBeNull();
    fixture.destroy();
  });

  it('opens the account and the cart where the store says, and in the preview where the preview says', async () => {
    const open = vi.fn();
    await TestBed.configureTestingModule({ imports: [StoreHeaderSection], providers: [{ provide: STORE_HEADER_OPEN, useValue: open }] }).compileComponents();
    const fixture = TestBed.createComponent(StoreHeaderSection);
    const header = createSection('header', 'header');
    fixture.componentRef.setInput('section', { ...header, settings: { ...header.settings, showCart: true, showAccount: true } });
    await fixture.whenStable();
    const press = (label: string): void => fixture.nativeElement.querySelector(`.sa-site-header-actions button[aria-label="${label}"]`).click();
    press('Carrito');
    press('Tu cuenta');
    expect(open.mock.calls).toEqual([['cart'], ['account']]);
    fixture.componentRef.setInput('preview', true);
    await fixture.whenStable();
    press('Carrito');
    expect(open).toHaveBeenCalledTimes(3);
    fixture.destroy();
  });

  it('marks an internal route and its children without marking home or similar prefixes', () => {
    expect(isStoreLinkActive('/', '/')).toBe(true);
    expect(isStoreLinkActive('/', '/tienda/producto')).toBe(false);
    expect(isStoreLinkActive('/tienda', '/tienda/producto?orden=1')).toBe(true);
    expect(isStoreLinkActive('/tienda', '/tiendas')).toBe(false);
    expect(isStoreLinkActive('https://example.com', '/')).toBe(false);
  });
  it('keeps the input open through the focusout caused by replacing the collapsed button', async () => {
    await TestBed.configureTestingModule({ imports: [StoreHeaderSection] }).compileComponents();
    const fixture = TestBed.createComponent(StoreHeaderSection);
    fixture.componentRef.setInput('section', createSection('header', 'header'));
    await fixture.whenStable();

    const search = fixture.nativeElement.querySelector('sa-search') as HTMLElement;
    const button = search.querySelector('button') as HTMLButtonElement;
    button.click();
    await fixture.whenStable();

    search.dispatchEvent(new FocusEvent('focusout', { bubbles: true, relatedTarget: null }));
    fixture.detectChanges();

    expect(fixture.componentInstance['searchOpen']()).toBe(true);

    search.dispatchEvent(new FocusEvent('focusin', { bubbles: true }));
    search.dispatchEvent(new FocusEvent('focusout', { bubbles: true, relatedTarget: document.body }));
    fixture.detectChanges();

    expect(fixture.componentInstance['searchOpen']()).toBe(false);
    fixture.destroy();
  });

  it('keeps the mobile search as a full input in the menu and the theme action in the header', async () => {
    await TestBed.configureTestingModule({ imports: [StoreHeaderSection] }).compileComponents();
    const fixture = TestBed.createComponent(StoreHeaderSection);
    fixture.componentRef.setInput('section', createSection('header', 'header'));
    await fixture.whenStable();

    const mobileHost = fixture.debugElement.query(By.css('[site-header-mobile] sa-search'));
    const mobileSearch = mobileHost.injector.get(SaSearch);
    expect(mobileSearch?.mode()).toBe('input');
    expect(mobileSearch?.widthRem()).toBeNull();
    const tools = fixture.nativeElement.querySelector('.sa-site-header-mobile-tools') as HTMLElement;
    const account = tools.querySelector('.sa-site-header-menu-actions') as HTMLElement;
    const menu = fixture.nativeElement.querySelector('.sa-site-header-menu') as HTMLElement;
    const search = menu.querySelector('.store-mobile-search') as HTMLElement;
    const firstLink = menu.querySelector('a') as HTMLElement;
    expect(search.compareDocumentPosition(firstLink) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    expect(firstLink.compareDocumentPosition(account) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    expect(search.closest('.sa-site-header-menu-search')).not.toBeNull();
    expect(account.closest('.sa-site-header-mobile-tools')).not.toBeNull();
    expect(fixture.nativeElement.querySelector('.sa-site-header-actions button[aria-label="Modo oscuro"]')).not.toBeNull();
    expect(fixture.nativeElement.querySelector('.sa-site-header-menu-actions')?.textContent).toContain('Tu cuenta');
    expect(fixture.nativeElement.querySelector('.store-mobile-search input')?.getAttribute('placeholder')).toBe('Buscar productos');
    fixture.destroy();
  });
});
