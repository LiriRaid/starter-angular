import type { Language } from '../../config/schema.js';
import { localized } from '../translate.js';
import { applyEdits, modify, parse } from 'jsonc-parser';
import type { ParseError } from 'jsonc-parser';
import { SyntaxKind } from 'ts-morph';
import { addToHead, removeInterFont, setDocumentLanguage } from './html.js';
import { addCallArgument, addProvider, parseSource } from './typescript.js';

const FORMATTING = { insertSpaces: true, tabSize: 2 } as const;

function parseJson<T>(text: string, file: string): T {
  const errors: ParseError[] = [];
  const value = parse(text, errors, { allowTrailingComma: true }) as T;
  if (errors.length > 0) throw new Error(`The ${file} file is not valid JSON.`);
  return value;
}

/**
 * The build of the storefront as in the maintainer's portfolio: `outputMode: "static"`, so every route is prerendered
 * into HTML and there is no Node server to run (no `ssr.entry`). The edit keeps the rest of angular.json as it was.
 */
export function toStaticOutput(text: string): string {
  const config = parseJson<{
    projects?: Record<string, { architect?: { build?: { options?: Record<string, unknown> } } }>;
  }>(text, 'angular.json');
  const [project, definition] = Object.entries(config.projects ?? {})[0] ?? [];
  const options = definition?.architect?.build?.options;
  if (project === undefined || !options) {
    throw new Error('Could not find the options of the "build" target of the application.');
  }
  const path = ['projects', project, 'architect', 'build', 'options'];
  let result = applyEdits(
    text,
    modify(text, [...path, 'outputMode'], 'static', { formattingOptions: FORMATTING }),
  );
  if ('ssr' in options) {
    result = applyEdits(
      result,
      modify(result, [...path, 'ssr'], undefined, { formattingOptions: FORMATTING }),
    );
  }
  return result;
}

/**
 * Keeps the whole stylesheet in its own file: an inlined critical part is written with the
 * light values and flashes before the rest arrives when the visitor is in dark mode.
 */
export function withoutInlinedCss(text: string): string {
  const config = parseJson<{
    projects?: Record<
      string,
      { architect?: { build?: { configurations?: { production?: object } } } }
    >;
  }>(text, 'angular.json');
  const [project, definition] = Object.entries(config.projects ?? {})[0] ?? [];
  if (project === undefined || !definition?.architect?.build?.configurations?.production)
    return text;
  return applyEdits(
    text,
    modify(
      text,
      ['projects', project, 'architect', 'build', 'configurations', 'production', 'optimization'],
      { styles: { minify: true, inlineCritical: false } },
      { formattingOptions: FORMATTING },
    ),
  );
}

const SERVER_PACKAGES = { dependencies: ['express'], devDependencies: ['@types/express'] } as const;

/**
 * What only the Node server of `ng add @angular/ssr` used: its `serve:ssr:<name>` script, `express` and its types. A
 * project without them is left as it is.
 */
export function withoutNodeServer(text: string): string {
  const manifest = parseJson<Record<string, Record<string, string> | undefined>>(
    text,
    'package.json',
  );
  let result = text;
  const remove = (path: string[]): void => {
    result = applyEdits(result, modify(result, path, undefined, { formattingOptions: FORMATTING }));
  };
  for (const script of Object.keys(manifest['scripts'] ?? {})) {
    if (script.startsWith('serve:ssr:')) remove(['scripts', script]);
  }
  for (const [section, names] of Object.entries(SERVER_PACKAGES)) {
    for (const name of names) if (manifest[section]?.[name] !== undefined) remove([section, name]);
  }
  return result;
}

const THEME_INITIALIZER = 'provideThemeInitializer';

/**
 * The providers of the storefront: it waits for the design of the store (`provideStorefront()`), its data comes from the
 * sample ports until the developer connects an API (`provideSampleData()`), and the store, not the light and dark of the
 * application, decides the mode, so `provideThemeInitializer()` goes, with its import.
 */
export function adaptStorefrontConfig(source: string): string {
  const file = parseSource(source);
  const array = file
    .getDescendantsOfKind(SyntaxKind.PropertyAssignment)
    .find((property) => property.getName() === 'providers')
    ?.getInitializerIfKind(SyntaxKind.ArrayLiteralExpression);
  if (!array) throw new Error('Could not find the "providers" array of the application config.');

  const initializer = array
    .getElements()
    .find((element) => element.getText() === `${THEME_INITIALIZER}()`);
  if (initializer) array.removeElement(initializer);
  for (const declaration of file.getImportDeclarations()) {
    const named = declaration
      .getNamedImports()
      .find((specifier) => specifier.getName() === THEME_INITIALIZER);
    if (!named) continue;
    if (declaration.getNamedImports().length === 1) declaration.remove();
    else named.remove();
  }
  const withStore = addProvider(file.getFullText(), 'provideStorefront()', [
    { module: '@shared/storefront/storefront.providers', names: ['provideStorefront'] },
  ]);
  const withScroll = addCallArgument(
    withStore,
    'provideRouter',
    "withInMemoryScrolling({ scrollPositionRestoration: 'top' })",
    [{ module: '@angular/router', names: ['withInMemoryScrolling'] }],
  );
  return addProvider(withScroll, 'provideSampleData()', [
    { module: './data.providers', names: ['provideSampleData'] },
  ]);
}

export const STORE_MODE_SCRIPT = '/assets/store-theme-init.js';

/**
 * The head of the storefront: Spanish, the site name for search engines, both colour schemes, the
 * fonts of the store (served by the store itself, preloaded so no other shows meanwhile) and the script that marks the
 * light or dark mode on `<html>` before anything is painted.
 */
export function addStorefrontHead(html: string, name: string, language: Language): string {
  const site = JSON.stringify({
    '@context': 'https://schema.org',
    '@type': 'WebSite',
    name,
    url: localized(language, 'https://ejemplo.com/', 'https://example.com/'),
  }).replaceAll('<', '\\u003c');
  return addToHead(removeInterFont(setDocumentLanguage(html, language)), STORE_MODE_SCRIPT, [
    localized(
      language,
      '<!-- El nombre del sitio en los resultados de Google. Cambia la dirección por la tuya. -->',
      '<!-- The name of the site in Google results. Change the address to yours. -->',
    ),
    `<script type="application/ld+json">${site}</script>`,
    '<meta name="color-scheme" content="light dark" />',
    localized(
      language,
      '<!-- La letra de la tienda y la de su nombre llegan antes del primer pintado. -->',
      '<!-- The store font and the one of its name arrive before the first paint. -->',
    ),
    '<link rel="preload" href="/assets/fonts/inter-latin-v21.woff2" as="font" type="font/woff2" crossorigin />',
    '<link rel="preload" href="/assets/fonts/cinzel-latin-v1.woff2" as="font" type="font/woff2" crossorigin />',
    localized(
      language,
      '<!-- Corre antes de cualquier estilo: marca el modo en <html> para que el primer pintado ya salga en él. -->',
      '<!-- Runs before any style: marks the mode on <html> so the first paint already uses it. -->',
    ),
    `<script src="${STORE_MODE_SCRIPT}"></script>`,
  ]);
}

const STORE_MODES_IMPORT = "@import './app/shared/store-sections/store-modes.css';";
const STORE_SCROLLBAR_IMPORT = "@import './styles/store-scrollbar-styles.css';";

const INTER_FACES = [
  [
    'inter-latin-ext-v21',
    'U+0100-02BA, U+02BD-02C5, U+02C7-02CC, U+02CE-02D7, U+02DD-02FF, U+0304, U+0308, U+0329, U+1D00-1DBF, U+1E00-1E9F, U+1EF2-1EFF, U+2020, U+20A0-20AB, U+20AD-20C4, U+2113, U+2C60-2C7F, U+A720-A7FF',
  ],
  [
    'inter-latin-v21',
    'U+0000-00FF, U+0131, U+0152-0153, U+02BB-02BC, U+02C6, U+02DA, U+02DC, U+0304, U+0308, U+0329, U+2000-206F, U+20AC, U+2122, U+2191, U+2193, U+2212, U+2215, U+FEFF, U+FFFD',
  ],
] as const;

/** The colours of the two modes where no section brings them, and Inter served by the store itself (SIL OFL). */
export function addStoreStyles(css: string, language: Language): string {
  if (css.includes(STORE_MODES_IMPORT)) return css;
  const eol = css.includes('\r\n') ? '\r\n' : '\n';
  const faces = INTER_FACES.map(
    ([file, range]) => `
@font-face {
  font-family: 'Inter';
  font-style: normal;
  font-weight: 100 900;
  font-display: block;
  src: url('/assets/fonts/${file}.woff2') format('woff2');
  unicode-range: ${range};
}
`,
  ).join('');
  const [modes, fonts] = localized(
    language,
    [
      'Qué colores de la tienda valen en cada modo: también donde no hay secciones que traigan estas reglas.',
      'Inter desde nuestro dominio: solo los dos juegos latinos, y el extendido se pide si algún texto lo usa.',
    ],
    [
      'Which store colors apply in each mode, also where no section brings these rules.',
      'Inter from our own domain: only the two Latin sets; the extended one is requested when a text uses it.',
    ],
  );
  const added = `/* ${modes} */
${STORE_MODES_IMPORT}
${STORE_SCROLLBAR_IMPORT}

/* ${fonts} */${faces}`;
  return `${css.trimEnd()}${eol}${added.replaceAll('\n', eol)}`;
}
