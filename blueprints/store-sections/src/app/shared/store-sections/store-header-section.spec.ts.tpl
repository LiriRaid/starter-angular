import { TestBed } from '@angular/core/testing';

import { createSection } from '@core/store-design/store-design';
import { StoreHeaderSection, isStoreLinkActive } from './store-header-section';

describe('StoreHeaderSection', () => {
  it('keeps the search border and focus ring neutral', async () => {
    await TestBed.configureTestingModule({ imports: [StoreHeaderSection] }).compileComponents();
    const fixture = TestBed.createComponent(StoreHeaderSection);
    fixture.componentRef.setInput('section', createSection('header', 'header'));
    await fixture.whenStable();
    const styles = Array.from(document.querySelectorAll('style')).map((style) => style.textContent ?? '').join('\n');
    expect(styles).toContain('--app-search-input-border: var(--store-control-accent)');
    expect(styles).toContain('--app-control-focus-ring: color-mix(in srgb, var(--store-control-accent) 60%, transparent)');
    fixture.destroy();
  });

  it('supplies the contrast colour of the chosen primary to the header badge', async () => {
    await TestBed.configureTestingModule({ imports: [StoreHeaderSection] }).compileComponents();
    const fixture = TestBed.createComponent(StoreHeaderSection);
    fixture.componentRef.setInput('section', createSection('header', 'header'));
    await fixture.whenStable();
    const styles = Array.from(document.querySelectorAll('style')).map((style) => style.textContent ?? '').join('\n');
    expect(styles).toContain('--sa-site-header-on-accent: var(--store-on-primary)');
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
});
