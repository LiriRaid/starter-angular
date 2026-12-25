import { applyEdits, modify, parse } from 'jsonc-parser';
import type { ParseError } from 'jsonc-parser';
import { SyntaxKind } from 'ts-morph';
import { addProvider, parseSource } from './typescript.js';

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
  return addProvider(withStore, 'provideSampleData()', [
    { module: './data.providers', names: ['provideSampleData'] },
  ]);
}

export const STORE_MODE_MARKER = '<!-- as:store-mode -->';

/**
 * As the portfolio does with its theme, a script in `<head>` runs before anything is painted. The server marked `<html>`
 * with the mode it painted, the background of each mode and whether the store follows the system (`data-store-system`,
 * painted light on the server, which does not know the browser). The mode wanted is the one the visitor chose (when the
 * header offers the switch) or, following the system, the browser's; when it is the other one the page gets its
 * background and is hidden until the application paints it in that mode, so it is never seen in one mode and then in the
 * other. Meanwhile `theme-switching` (`base-elements-styles.css`) keeps colour transitions at 0 s: the header's background
 * would otherwise still be fading from the other mode when the page shows. If the application never paints, the page
 * shows itself after 3 s. The key `store-mode` is `STORE_MODE_KEY` of `storefront.service.ts`.
 */
export function addStoreModeScript(html: string, prefix: string): string {
  if (html.includes(STORE_MODE_MARKER)) return html;
  if (!html.includes('</head>')) throw new Error('Could not find the closing </head> tag.');
  const block = `    ${STORE_MODE_MARKER}
    <style>
      html.store-mode-pending ${prefix}-root {
        opacity: 0;
        animation: store-mode-shown 0s 3s forwards;
      }

      @keyframes store-mode-shown {
        to {
          opacity: 1;
        }
      }
    </style>
    <script>
      (function () {
        var root = document.documentElement;
        var shown = root.getAttribute('data-store-mode');
        var wanted = null;
        try {
          var stored = localStorage.getItem('store-mode');
          if (root.hasAttribute('data-visitor-switch') && (stored === 'light' || stored === 'dark')) wanted = stored;
        } catch (error) {}
        if (!wanted && root.hasAttribute('data-store-system') && window.matchMedia) wanted = window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
        if (!wanted || wanted === shown) return;
        root.classList.add('store-mode-pending', 'theme-switching');
        root.classList.toggle('dark', wanted === 'dark');
        root.style.colorScheme = wanted;
        root.style.backgroundColor = root.getAttribute('data-store-bg-' + wanted) || '';
      })();
    </script>
`;
  return html.replace('</head>', `${block}  </head>`);
}
