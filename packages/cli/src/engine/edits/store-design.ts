import type { Language } from '../../config/schema.js';
import { localized } from '../translate.js';
import { addComponentImport, addNamedImports, parseSource } from './typescript.js';

const appearanceTab = (language: Language): string =>
  localized(
    language,
    "{ id: 'appearance', label: 'Apariencia' },",
    "{ id: 'appearance', label: 'Appearance' },",
  );
const storeTabs = (language: Language): string =>
  localized(
    language,
    "{ id: 'appearance', label: 'Apariencia para Backoffice' },\n    { id: 'store-appearance', label: 'Apariencia para Ecommerce' },",
    "{ id: 'appearance', label: 'Backoffice appearance' },\n    { id: 'store-appearance', label: 'Ecommerce appearance' },",
  );
const THEME_CASE = "        @case ('theme') {";

/**
 * The design preferences page of a backoffice for ecommerce (ADR-0030): its Apariencia tab is the one of the
 * backoffice, and the one of the store follows it. A page that already has it is left as it is; one the developer
 * rewrote stops the stage naming what is missing.
 */
export function addStoreTabToPageClass(source: string, language: Language): string {
  const APPEARANCE_TAB = appearanceTab(language);
  let edited = source;
  if (!source.includes("id: 'store-appearance'")) {
    if (!source.includes(APPEARANCE_TAB)) {
      throw new Error(`it has no ${APPEARANCE_TAB} tab to put the ecommerce one after.`);
    }
    edited = source.replace(APPEARANCE_TAB, storeTabs(language));
  }
  return addComponentImport(
    edited,
    'PreferenceDesign',
    'StoreAppearanceTab',
    './tabs/store-appearance-tab',
  );
}

export function addStoreTabToPageTemplate(html: string, prefix: string): string {
  if (html.includes(`<${prefix}-store-appearance-tab />`)) return html;
  if (!html.includes(THEME_CASE)) {
    throw new Error(`it has no @case ('theme') to put the ecommerce tab before.`);
  }
  return html.replace(
    THEME_CASE,
    `        @case ('store-appearance') {\n          <${prefix}-store-appearance-tab />\n        }\n${THEME_CASE}`,
  );
}

/** The four tabs, written on one line or, once formatted, one per line. */
const specTabs = (language: Language): RegExp =>
  localized(
    language,
    /\[\s*'Apariencia',\s*'Tema',\s*'UI',\s*'Otros',?\s*\]/,
    /\[\s*'Appearance',\s*'Theme',\s*'UI',\s*'Other',?\s*\]/,
  );
const specStoreTabs = (language: Language): string =>
  localized(
    language,
    "['Apariencia para Backoffice', 'Apariencia para Ecommerce', 'Tema', 'UI', 'Otros']",
    "['Backoffice appearance', 'Ecommerce appearance', 'Theme', 'UI', 'Other']",
  );

/** The spec of the page expects the tabs it has; one the developer changed is left as it is. */
export function addStoreTabToPageSpec(source: string, language: Language): string {
  return source.replace(specTabs(language), specStoreTabs(language));
}

/** The ecommerce-only palette follows the color-mode section within the shared theme settings group. */
export function addStorePaletteToThemeTab(source: string, prefix: string): string {
  const tag = `<${prefix}-store-palette-editor />`;
  if (source.includes(tag)) return source;
  const modeGroup = source.match(/<section\b[^>]*data-mode-group[^>]*>[\s\S]*?<\/section>/);
  if (!modeGroup || modeGroup.index === undefined)
    throw new Error('The theme tab has no color-mode group for the ecommerce palette.');
  const end = modeGroup.index + modeGroup[0].length;
  return `${source.slice(0, end)}\n    <sa-divider class="!my-0 !px-0" data-store-palette-divider />\n    ${tag}${source.slice(end)}`;
}

/** Initializes the independent palette when the ecommerce preferences page opens, before a tab can save. */
export function initializeStorePaletteOnPreferencesPage(source: string): string {
  const file = parseSource(source);
  const page = file.getClass('PreferenceDesign');
  if (!page)
    throw new Error(
      'Could not find the PreferenceDesign class to initialize the ecommerce palette.',
    );
  const constructor = page.getConstructors()[0];
  if (constructor) {
    if (!constructor.getBodyText()?.includes('inject(StorePaletteService)'))
      constructor.addStatements('inject(StorePaletteService);');
  } else {
    page.addConstructor({ statements: 'inject(StorePaletteService);' });
  }
  addNamedImports(file, { module: '@angular/core', names: ['inject'] });
  addNamedImports(file, {
    module: '@shared/store-design/store-palette.service',
    names: ['StorePaletteService'],
  });
  return file.getFullText();
}
