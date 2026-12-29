import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { createSection } from '@shared/store-design/store-design';
import { StoreDocumentSource } from '@shared/storefront/store-document';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { StoreShell } from './store-shell';

/** Si una regla del modo oscuro alcanza ese elemento: sin ella sus colores oscuros no se eligen hasta que arranca la app. */
function darkReaches(element: Element): boolean {
  const rules = Array.from(document.styleSheets).flatMap((sheet) => Array.from(sheet.cssRules));
  return rules.some((rule) => rule instanceof CSSStyleRule && rule.selectorText.includes('.dark') && !!rule.style.getPropertyValue('--store-bg') && element.matches(rule.selectorText));
}

describe('StoreShell', () => {
  afterEach(() => document.documentElement.classList.remove('dark'));

  it('lleva los colores de ambos modos, así la página del servidor está bien en cualquiera antes de arrancar la app', async () => {
    const stored = { storeDesign: { theme: { visitorSwitch: true }, sections: [createSection('header', 'h')] } };
    TestBed.configureTestingModule({ imports: [StoreShell], providers: [provideRouter([]), { provide: StoreDocumentSource, useValue: { load: () => Promise.resolve(stored) } }] });
    await TestBed.inject(StorefrontService).load();
    const fixture = TestBed.createComponent(StoreShell);
    await fixture.whenStable();
    const shell = (fixture.nativeElement as HTMLElement).querySelector<HTMLElement>('main.store-shell')!;
    const colour = (name: string) => shell.style.getPropertyValue(name);
    expect(colour('--store-bg')).toBe('');
    expect(colour('--light-store-bg')).not.toBe('');
    expect(colour('--dark-store-bg')).not.toBe('');
    expect(colour('--dark-store-bg')).not.toBe(colour('--light-store-bg'));
    document.documentElement.classList.add('dark');
    expect(darkReaches(shell)).toBe(true);
  });
});
