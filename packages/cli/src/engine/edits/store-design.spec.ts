import { describe, expect, it } from 'vitest';
import {
  addStoreTabToPageClass,
  addStoreTabToPageSpec,
  addStoreTabToPageTemplate,
  addStorePaletteToThemeTab,
  initializeStorePaletteOnPreferencesPage,
} from './store-design.js';

const HTML = `<div>
      @switch (activeTab()) {
        @case ('appearance') {
          <app-appearance-tab />
        }
        @case ('theme') {
          <app-theme-tab />
        }
      }
</div>
`;

const CLASS = `import { Component, signal } from '@angular/core';

@Component({ selector: 'app-preference-design', imports: [], template: '' })
export class PreferenceDesign {
  readonly tabs: readonly SaTab[] = [
    { id: 'appearance', label: 'Apariencia' },
    { id: 'theme', label: 'Tema' },
  ];
}
`;

describe('store design edits of the design preferences page (ADR-0030)', () => {
  it('renames the appearance tab for the backoffice and adds the one for the ecommerce after it', () => {
    const edited = addStoreTabToPageClass(CLASS, 'es');
    expect(edited).toContain(
      "{ id: 'appearance', label: 'Apariencia para Backoffice' },\n    { id: 'store-appearance', label: 'Apariencia para Ecommerce' },\n    { id: 'theme'",
    );
    expect(edited).toContain("import { StoreAppearanceTab } from './tabs/store-appearance-tab';");
    expect(edited).toContain('imports: [StoreAppearanceTab]');
    expect(addStoreTabToPageClass(edited, 'es')).toBe(edited);
  });

  it('shows the tab for the ecommerce after the one for the backoffice', () => {
    const edited = addStoreTabToPageTemplate(HTML, 'shop');
    expect(edited).toContain(
      "<app-appearance-tab />\n        }\n        @case ('store-appearance') {\n          <shop-store-appearance-tab />\n        }\n        @case ('theme') {",
    );
    expect(addStoreTabToPageTemplate(edited, 'shop')).toBe(edited);
  });

  it('expects the five tabs in the spec of the page', () => {
    const spec = "expect(tabs).toEqual(['Apariencia', 'Tema', 'UI', 'Otros']);";
    const edited = addStoreTabToPageSpec(spec, 'es');
    expect(edited).toBe(
      "expect(tabs).toEqual(['Apariencia para Backoffice', 'Apariencia para Ecommerce', 'Tema', 'UI', 'Otros']);",
    );
    expect(addStoreTabToPageSpec(edited, 'es')).toBe(edited);
    expect(
      addStoreTabToPageSpec("[\n  'Apariencia',\n  'Tema',\n  'UI',\n  'Otros',\n]", 'es'),
    ).toBe("['Apariencia para Backoffice', 'Apariencia para Ecommerce', 'Tema', 'UI', 'Otros']");
    expect(addStoreTabToPageSpec('mine', 'es')).toBe('mine');
  });

  it('stops on a page the developer rewrote', () => {
    expect(() =>
      addStoreTabToPageClass('export class PreferenceDesign { readonly tabs = []; }', 'es'),
    ).toThrow(/appearance/);
    expect(() => addStoreTabToPageTemplate('<p>mine</p>', 'app')).toThrow(/theme/);
  });

  it('adds the independent palette only to the ecommerce project theme tab', () => {
    const theme = `<div data-theme-settings-container>
  <section data-mode-group><app-mode-switch label="Modo de color" /></section>
</div>`;
    const edited = addStorePaletteToThemeTab(theme, 'shop');
    expect(edited).toContain(
      '<section data-mode-group><app-mode-switch label="Modo de color" /></section>\n    <sa-divider class="!my-0 !px-0" data-store-palette-divider />\n    <shop-store-palette-editor />',
    );
    expect(addStorePaletteToThemeTab(edited, 'shop')).toBe(edited);
    expect(() => addStorePaletteToThemeTab('<p>custom</p>', 'shop')).toThrow(/color-mode group/);
  });

  it('initializes the independent palette before a preferences tab can save', () => {
    const source = `import { Component, inject } from '@angular/core';\nexport class PreferenceDesign { }`;
    const edited = initializeStorePaletteOnPreferencesPage(source);
    expect(edited).toContain(
      "import { StorePaletteService } from '@shared/store-design/store-palette.service';",
    );
    expect(edited).toContain('constructor() {\n    inject(StorePaletteService);\n  }');
    expect(initializeStorePaletteOnPreferencesPage(edited)).toBe(edited);
  });
});
