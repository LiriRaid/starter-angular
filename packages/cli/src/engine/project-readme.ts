import { readFile, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { CAPABILITIES, type CapabilityCategory } from '../config/capabilities.js';
import type { Language, StarterOptions } from '../config/schema.js';
import { installedComponentIds } from './components/installed.js';
import { servePortOf } from './edits/angular-json.js';
import { localized } from './translate.js';

const README = 'README.md';

/**
 * The part of the README that describes what the project has lives between these two markers
 * (ADR-0024). Generating or adding something rewrites only that block; whatever the developer
 * writes outside of it is never touched.
 */
export const PROJECT_START = '<!-- sa:project -->';
export const PROJECT_END = '<!-- /sa:project -->';

/** The sections `ng new` writes in its README, which the Starter Angular README has no use for. */
const ANGULAR_SECTIONS = new Set([
  'development server',
  'code scaffolding',
  'building',
  'running unit tests',
  'running end-to-end tests',
  'additional resources',
]);

/**
 * True for the README `ng new` writes and nobody has touched: its signature line is there and every
 * heading is one of its own, so a section the developer added makes it theirs.
 */
function isAngularReadme(text: string): boolean {
  if (
    !/This project was generated using \[Angular CLI\]\(https:\/\/github\.com\/angular\/angular-cli\)/.test(
      text,
    )
  ) {
    return false;
  }
  const headings = text
    .split(/\r?\n/)
    .filter((line) => /^#{1,6} /.test(line))
    .slice(1);
  return headings.every((line) =>
    ANGULAR_SECTIONS.has(line.replace(/^#+ /, '').trim().toLowerCase()),
  );
}

const labelOf = (category: CapabilityCategory, id: string): string =>
  CAPABILITIES[category].find((option) => option.id === id)?.label ?? id;

/** What the quality scripts of ADR-0027 do, in the order the README lists them. */
const QUALITY_SCRIPTS: readonly (readonly [script: string, es: string, en: string])[] = [
  [
    'test:watch',
    'ejecuta las pruebas unitarias y las repite con cada cambio',
    'runs the unit tests and runs them again on every change',
  ],
  [
    'lint',
    'revisa el código y las plantillas con ESLint',
    'checks the code and the templates with ESLint',
  ],
  ['lint:fix', 'corrige lo que ESLint puede corregir', 'fixes what ESLint can fix'],
  ['format', 'da formato al código con Prettier', 'formats the code with Prettier'],
  [
    'format:check',
    'comprueba que el código esté formateado (para CI)',
    'checks that the code is formatted (for CI)',
  ],
];

/** The labels of the registry that have a Spanish name in the README. */
const SPANISH_LABELS: Readonly<Record<string, string>> = {
  'Client-Side Rendering': 'Renderizado en el cliente',
  'Default Angular SSR': 'SSR de Angular',
  'Starter Angular SSR + Incremental Hydration':
    'SSR de Starter Angular con hidratación incremental',
  'Floating (wide)': 'Flotante (ancha)',
  'Compact sidebar (joined)': 'Barra lateral compacta (unida)',
};

/** The commands of the project, in the syntax of its package manager; the quality ones only when the project has the script. */
function commandsOf(
  packageManager: string,
  scripts: ReadonlySet<string>,
  language: Language,
  port: number,
): string[] {
  const run = (script: string): string =>
    packageManager === 'npm' ? `npm run ${script}` : `${packageManager} ${script}`;
  return [
    localized(
      language,
      `- \`${packageManager} start\`: inicia el servidor de desarrollo (http://localhost:${port}).`,
      `- \`${packageManager} start\`: starts the development server (http://localhost:${port}).`,
    ),
    localized(
      language,
      `- \`${run('build')}\`: compila la aplicación en \`dist/\`.`,
      `- \`${run('build')}\`: builds the application into \`dist/\`.`,
    ),
    localized(
      language,
      `- \`${packageManager} test\`: ejecuta las pruebas unitarias (\`sa test\` hace lo mismo desde el CLI).`,
      `- \`${packageManager} test\`: runs the unit tests (\`sa test\` does the same from the CLI).`,
    ),
    ...QUALITY_SCRIPTS.filter(([script]) => scripts.has(script)).map(
      ([script, es, en]) => `- \`${run(script)}\`: ${localized(language, es, en)}.`,
    ),
  ];
}

/** The names of the scripts of the project; none when it has no readable package.json. */
async function scriptsOf(targetDir: string): Promise<Set<string>> {
  const text = await readFile(join(targetDir, 'package.json'), 'utf8').catch(() => undefined);
  try {
    const scripts: unknown = text === undefined ? undefined : JSON.parse(text).scripts;
    return new Set(scripts && typeof scripts === 'object' ? Object.keys(scripts) : []);
  } catch {
    return new Set();
  }
}

async function projectBlock(
  targetDir: string,
  options: StarterOptions,
  eol: string,
): Promise<string> {
  const { language } = options;
  const t = (es: string, en: string): string => localized(language, es, en);
  const label = (category: CapabilityCategory, id: string): string => {
    const english = labelOf(category, id);
    return t(SPANISH_LABELS[english] ?? english, english);
  };
  const components = await installedComponentIds(targetDir);
  const structured = options.architecture !== 'angular-default';
  const has: string[] = [
    `- **${t('Arquitectura', 'Architecture')}**: ${label('architecture', options.architecture)}${structured ? t(' (`core/`, `features/` y `shared/`, con los alias `@core`, `@features` y `@shared`)', ' (`core/`, `features/` and `shared/`, with the `@core`, `@features` and `@shared` aliases)') : ''}.`,
    `- **${t('Rutas', 'Routing')}**: ${label('routing', options.routing)}.`,
    `- **${t('Estilos', 'Styles')}**: ${options.tailwind ? 'Tailwind CSS' : label('style', options.style)}.`,
    `- **${t('Renderizado', 'Rendering')}**: ${label('rendering', options.rendering)}.`,
    ...(options.ssrPurpose === 'ecommerce'
      ? [
          t(
            '- **Tienda**: el inicio dibuja las secciones del diseño publicado con las piezas de `src/app/shared/store-sections`, las mismas que muestra la vista previa de un Backoffice para Ecommerce. Todas las rutas se prerenderizan (`outputMode: "static"`) con hidratación incremental. El diseño, el catálogo, la cuenta, los pedidos, el chat y el boletín de novedades salen de puertos con datos de ejemplo que reaccionan a lo que hace el visitante; cambia `provideSampleData()` por `provideHttpData()` en `src/app/app.config.ts` (`src/app/data.providers.ts`) cuando tu API responda los endpoints que nombra cada adaptador `http-*.ts`.',
            '- **Storefront**: the home draws the sections of the published design with the pieces of `src/app/shared/store-sections`, the same a Backoffice for Ecommerce previews. Every route is prerendered (`outputMode: "static"`) with incremental hydration. The design, the catalogue, the account, the orders, the chat and the newsletter come from ports with sample data that reacts to what the visitor does; switch `provideSampleData()` for `provideHttpData()` in `src/app/app.config.ts` (`src/app/data.providers.ts`) once your API answers the endpoints each `http-*.ts` adapter names.',
          ),
        ]
      : []),
    ...(options.appShell === 'starter'
      ? [
          t(
            `- **Estructura de la aplicación**: ${label('appShell', options.appShell)}, con la disposición ${label('layout', options.layout)}.`,
            `- **Application shell**: ${label('appShell', options.appShell)}, with the ${label('layout', options.layout)} layout.`,
          ),
        ]
      : []),
    ...(options.presence === 'starter'
      ? [`- **${t('Presencia', 'Presence')}**: ${label('presence', options.presence)}.`]
      : []),
    ...(components.length > 0
      ? [
          t(
            `- **Componentes**: ${components.length} componentes \`sa-\` en \`src/app/shared/components\` (la lista está en su README).`,
            `- **Components**: ${components.length} \`sa-\` components in \`src/app/shared/components\` (see its README for the list).`,
          ),
        ]
      : []),
    ...(options.uiSystem === 'starter'
      ? [
          t(
            `- **UI System**: ${label('uiSystem', options.uiSystem)}, el catálogo de los componentes en la pestaña UI de la página de preferencias de diseño.`,
            `- **UI System**: ${label('uiSystem', options.uiSystem)}, the catalog of the components in the UI tab of the design preferences page.`,
          ),
        ]
      : []),
    ...(options.icons === 'none'
      ? []
      : [`- **${t('Iconos', 'Icons')}**: ${label('icons', options.icons)}.`]),
  ];
  const commands = [
    ...commandsOf(
      options.packageManager,
      await scriptsOf(targetDir),
      language,
      servePortOf(await readFile(join(targetDir, 'angular.json'), 'utf8').catch(() => '')),
    ),
    ...(structured
      ? [
          t(
            '- `sa generate feature <name>`: crea una feature en `src/app/features`.',
            '- `sa generate feature <name>`: creates a feature in `src/app/features`.',
          ),
        ]
      : []),
    t(
      '- `sa add <capability>`: agrega lo que al proyecto le falta (componentes, rutas, estructura de la aplicación, UI System, iconos, presencia, renderizado, arquitectura); `sa list` muestra las opciones.',
      '- `sa add <capability>`: adds what the project lacks (components, routing, app shell, UI System, icons, presence, rendering, architecture); `sa list` shows the options.',
    ),
    t(
      '- `sa info`: muestra lo que tiene este proyecto. `sa doctor`: comprueba que esté sano.',
      '- `sa info`: shows what this project has. `sa doctor`: checks that it is healthy.',
    ),
  ];
  return [
    t(
      'Generado con [Starter Angular](https://github.com/LiriRaid/starter-angular) sobre Angular CLI.',
      'Generated with [Starter Angular](https://github.com/LiriRaid/starter-angular) on top of the Angular CLI.',
    ),
    '',
    t('## Qué tiene este proyecto', '## What this project has'),
    '',
    ...has,
    '',
    t(
      'Las elecciones están en `starter-angular.config.json`; `sa` mantiene al día esta sección cuando agregas piezas, así que escribe tus notas fuera de las dos marcas.',
      'The choices are in `starter-angular.config.json`; this section is kept up to date by `sa` as you add pieces, so write your own notes outside the two markers.',
    ),
    '',
    t('## Comandos', '## Commands'),
    '',
    ...commands,
  ].join(eol);
}

/** Does `refreshProjectReadme` rewrite this README? Only the one `ng new` writes or one that has the block. */
export function rewritesProjectReadme(current: string): boolean {
  const start = current.indexOf(PROJECT_START);
  return isAngularReadme(current) || (start >= 0 && current.indexOf(PROJECT_END) >= start);
}

export interface ProjectReadme {
  targetDir: string;
  /** The project name, as typed by the user. */
  name: string;
  options: StarterOptions;
}

/**
 * Keeps the README of the project describing what it has. A README that still is the one `ng new`
 * writes becomes a Starter Angular one; one that has the block gets only the block rewritten; any
 * other README, or none, is the developer's and is left exactly as it is.
 */
export async function refreshProjectReadme({
  targetDir,
  name,
  options,
}: ProjectReadme): Promise<void> {
  const path = join(targetDir, README);
  const current = await readFile(path, 'utf8').catch(() => undefined);
  // `ng new` always writes one: a project without a README is one whose developer removed it.
  if (current === undefined) return;
  const eol = current.includes('\r\n') ? '\r\n' : '\n';
  const block = `${PROJECT_START}${eol}${await projectBlock(targetDir, options, eol)}${eol}${PROJECT_END}`;

  if (isAngularReadme(current)) {
    await writeFile(path, `# ${name}${eol}${eol}${block}${eol}`);
    return;
  }
  const start = current.indexOf(PROJECT_START);
  const end = current.indexOf(PROJECT_END);
  if (start < 0 || end < start) return;
  const updated = `${current.slice(0, start)}${block}${current.slice(end + PROJECT_END.length)}`;
  if (updated !== current) await writeFile(path, updated);
}
