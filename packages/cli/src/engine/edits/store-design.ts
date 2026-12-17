import { addComponentImport } from './typescript.js';

const APPEARANCE_TAB = "{ id: 'appearance', label: 'Apariencia' },";
const STORE_TABS =
  "{ id: 'appearance', label: 'Apariencia para Backoffice' },\n    { id: 'store-appearance', label: 'Apariencia para Ecommerce' },";
const THEME_CASE = "        @case ('theme') {";

/**
 * The design preferences page of a backoffice for ecommerce (ADR-0030): its Apariencia tab is the one of the
 * backoffice, and the one of the store follows it. A page that already has it is left as it is; one the developer
 * rewrote stops the stage naming what is missing.
 */
export function addStoreTabToPageClass(source: string): string {
  let edited = source;
  if (!source.includes("id: 'store-appearance'")) {
    if (!source.includes(APPEARANCE_TAB)) {
      throw new Error(`it has no ${APPEARANCE_TAB} tab to put the ecommerce one after.`);
    }
    edited = source.replace(APPEARANCE_TAB, STORE_TABS);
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
const SPEC_TABS = /\[\s*'Apariencia',\s*'Tema',\s*'UI',\s*'Otros',?\s*\]/;
const SPEC_STORE_TABS =
  "['Apariencia para Backoffice', 'Apariencia para Ecommerce', 'Tema', 'UI', 'Otros']";

/** The spec of the page expects the tabs it has; one the developer changed is left as it is. */
export function addStoreTabToPageSpec(source: string): string {
  return source.replace(SPEC_TABS, SPEC_STORE_TABS);
}
