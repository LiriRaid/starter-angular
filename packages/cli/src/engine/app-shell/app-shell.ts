import type { Language } from '../../config/schema.js';
import { readFile, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { BACKOFFICE_COMPONENT_IDS } from '../../config/components.js';
import { BLUEPRINTS_ROOT, copyBlueprint, renderTemplate } from '../blueprint.js';
import { catalogFor, localized, translate } from '../translate.js';
import { componentsProfile } from '../components/components.js';
import {
  SERVE_PORTS,
  addBuildOptions,
  setApplicationBudgets,
  setServePort,
  type AssetEntry,
} from '../edits/angular-json.js';
import {
  addComponentProvider,
  addNavigationGroups,
  wrapRoutesInLayout,
  type NavigationGroupSpec,
} from '../edits/layout.js';
import { addDependencies } from '../edits/package-json.js';
import { planEdit, writeEdits, type PlannedEdit } from '../edits/planned.js';
import { addIgnoredBuilds } from '../edits/pnpm-workspace.js';
import { pathExists } from '../fs.js';
import { addToHead, setDocumentLanguage } from '../edits/html.js';
import { addComponentStyles, addFeatureStyles } from '../edits/styles.js';
import {
  addLoginRoute,
  addProvider,
  addRoutes,
  addToastHost,
  hasOwnRoutes,
  TOAST_HOST,
  type RouteSpec,
} from '../edits/typescript.js';
import type { FilePlan } from '../plan.js';
import { planGeneratedReadmes, refreshGeneratedReadmes } from '../readme.js';

const APP = 'src/app/app.ts';
const APP_TEMPLATE = 'src/app/app.html';
const INDEX_HTML = 'src/index.html';
/** Only for a new panel: in a project with its own site it would take its pages out of the search engines. */
const ROBOTS = 'public/robots.txt';
const APP_CONFIG = 'src/app/app.config.ts';
const APP_ROUTES = 'src/app/app.routes.ts';
const STYLES = 'src/styles.css';
const TREE = 'src/app/features/app-shell/navigation/navigation.data.ts';
const PACKAGE_JSON = 'package.json';
const ANGULAR_JSON = 'angular.json';
const PNPM_WORKSPACE = 'pnpm-workspace.yaml';
const HOME_FOLDER = 'src/app/features/home';
const HOME_ROUTES_FILE = `${HOME_FOLDER}/home.routes.ts`;
/** The files of the neutral home the architecture writes. */
const HOME_FILES = ['home.ts', 'home.html', 'home.css', 'home.spec.ts', 'home.routes.ts'].map(
  (file) => `${HOME_FOLDER}/${file}`,
);
const HOME_DATA = `${HOME_FOLDER}/home.data.ts`;
const ARCHITECTURE = join(BLUEPRINTS_ROOT, 'architectures', 'screaming');

/**
 * The components the shell and the backoffice draw with (ADR-0008, ADR-0035): every component but the ones of a store.
 * Their imports come with them.
 */
export const SHELL_COMPONENTS: readonly string[] = BACKOFFICE_COMPONENT_IDS;

/** The design preferences page of the user menu (ADR-0010). */
export const PREFERENCE_DESIGN_FEATURE = 'preference-design';

/** The script that marks light or dark on `<html>` before the first paint. */
const THEME_INIT = '/assets/theme-init.js';

/** The modules of the backoffice (ADR-0035), in the order of the menu. */
export const BACKOFFICE_FEATURES = [
  'metrics',
  'notifications',
  'users',
  'orders',
  'customers',
  'conversations',
  'mail',
  'products',
  'login',
  'docs',
] as const;

/** Global stylesheets of the shell below `src/styles/features`, in the order they are imported. */
const SHELL_STYLES = [
  'sidebar-styles',
  'breadcrumb-styles',
  'user-menu-styles',
  'design-preferences-styles',
  'layout-modes-styles',
  'presence-styles',
];

/** Global stylesheets of the modules below `src/styles/components`, next to the ones of the components. */
const MODULE_STYLES = [
  'access-message-styles',
  'channel-styles',
  'mention-styles',
  'report-table-styles',
];

/** The packages the modules import: the PDF and Excel files of Métricas, the animation of the login, the composer. */
export const BACKOFFICE_PACKAGES: Readonly<Record<string, string>> = {
  gsap: '^3.15.0',
  jspdf: '4.2.1',
  'jspdf-autotable': '5.0.9',
  'pdfjs-dist': '^6.5.438',
  'write-excel-file': '4.1.23',
  // The editor of the composer of Conversaciones and Buzón.
  '@tiptap/core': '^3.35.3',
  '@tiptap/extension-mention': '^3.35.3',
  '@tiptap/extensions': '^3.35.3',
  '@tiptap/starter-kit': '^3.35.3',
  '@tiptap/suggestion': '^3.35.3',
};

/** The worker of pdf.js, which draws the preview of the PDF of Métricas, served next to the application. */
const PDF_WORKER: AssetEntry = {
  glob: 'pdf.worker.min.mjs',
  input: 'node_modules/pdfjs-dist/build',
  output: 'assets/pdfjs',
};
/** What jsPDF loads as CommonJS: listed so the build does not warn about it. */
const COMMONJS = ['canvg', 'core-js', 'html2canvas', 'raf', 'rgbcolor'];

const LAYOUT = { file: '@features/app-shell/layout/main/main', exportName: 'Main' };

/** The routes of the modules, for a project whose routes are its own (`sa add app-shell`). */
const MODULE_ROUTES: readonly RouteSpec[] = [
  ['metrics', 'metrics', 'METRICS_ROUTES'],
  ['notifications', 'notifications', 'NOTIFICATIONS_ROUTES'],
  ['users', 'users', 'USERS_ROUTES'],
  ['roles', 'users', 'ROLES_ROUTES'],
  ['permissions', 'users', 'PERMISSIONS_ROUTES'],
  ['orders', 'orders', 'ORDERS_ROUTES'],
  ['customers', 'customers', 'CUSTOMERS_ROUTES'],
  ['conversations', 'conversations', 'CONVERSATIONS_ROUTES'],
  ['mail', 'mail', 'MAIL_ROUTES'],
  ['products', 'products', 'PRODUCTS_ROUTES'],
  [PREFERENCE_DESIGN_FEATURE, PREFERENCE_DESIGN_FEATURE, 'PREFERENCE_DESIGN_ROUTES'],
  ['docs', 'docs', 'DOCS_ROUTES'],
].map(([path, feature, exportName]) => ({
  path: path!,
  lazy: { file: `@features/${feature}/${feature}.routes`, exportName: exportName! },
}));

/** The route and the menu of the home, for a project that has none. */
const HOME_ROUTE: RouteSpec = {
  path: 'home',
  lazy: { file: '@features/home/home.routes', exportName: 'HOME_ROUTES' },
};
const homeGroup = (language: Language): NavigationGroupSpec => ({
  label: 'General',
  items: [
    { id: 'home', title: localized(language, 'Inicio', 'Home'), icon: 'Home', link: '/home' },
  ],
});

/** The menu of the modules, for a project whose navigation is its own (`sa add app-shell`). */
const moduleGroups = (language: Language): readonly NavigationGroupSpec[] => [
  {
    label: localized(language, 'Administración', 'Administration'),
    items: [
      {
        id: 'metrics',
        title: localized(language, 'Métricas', 'Metrics'),
        icon: 'LayoutGrid',
        link: '/metrics',
      },
      {
        id: 'notifications',
        title: localized(language, 'Notificaciones', 'Notifications'),
        icon: 'Bell',
        link: '/notifications',
      },
      {
        id: 'users',
        title: localized(language, 'Usuarios', 'Users'),
        icon: 'Users',
        link: '/users',
      },
      { id: 'roles', title: 'Roles', icon: 'ShieldCheck', link: '/roles' },
      {
        id: 'permissions',
        title: localized(language, 'Permisos', 'Permissions'),
        icon: 'Lock',
        link: '/permissions',
      },
      {
        id: 'orders',
        title: localized(language, 'Órdenes', 'Orders'),
        icon: 'Receipt',
        link: '/orders',
      },
      {
        id: 'customers',
        title: localized(language, 'Clientes', 'Customers'),
        icon: 'BookUser',
        link: '/customers',
      },
    ],
  },
  {
    label: localized(language, 'Mensajería', 'Messaging'),
    items: [
      {
        id: 'conversations',
        title: localized(language, 'Conversaciones', 'Conversations'),
        icon: 'MessagesSquare',
        link: '/conversations',
      },
      { id: 'mail', title: localized(language, 'Buzón', 'Inbox'), icon: 'Mail', link: '/mail' },
    ],
  },
  {
    label: localized(language, 'Sistema', 'System'),
    items: [
      {
        id: 'products',
        title: localized(language, 'Productos', 'Products'),
        icon: 'Tag',
        link: '/products',
      },
      {
        id: 'docs',
        title: localized(language, 'Boletín del proyecto', 'Project bulletin'),
        icon: 'FileText',
        link: '/docs',
      },
      {
        id: PREFERENCE_DESIGN_FEATURE,
        title: localized(language, 'Preferencias de Diseño', 'Design preferences'),
        icon: 'SlidersHorizontal',
        link: `/${PREFERENCE_DESIGN_FEATURE}`,
        hidden: true,
      },
    ],
  },
];

export interface AppShellProject {
  targetDir: string;
  /** The project name, as typed by the user. */
  name: string;
  /** Selector prefix of the application components. */
  prefix: string;
  language: Language;
  /** Initial layout for a newly generated application. */
  layout?: 'compact-joined' | 'floating-wide';
}

/**
 * The application shell and the backoffice it frames (ADR-0008, ADR-0035): the layout, sidebar, header, breadcrumb and
 * presence, and the modules (Inicio, Métricas, Notificaciones, Usuarios, Roles, Permisos,
 * Órdenes, Clientes, Conversaciones, Buzón, Productos and the login), each behind a port with stateful sample data and
 * an HTTP adapter. It brings the components it draws with; the design base and the starter routing must be there.
 */
export const appShellProfile = {
  /** Project files (forward slashes) that must exist once the shell has been applied. */
  requiredFiles: [
    'src/app/features/app-shell/layout/main/main.ts',
    'src/app/features/app-shell/layout/sidebar/sidebar.ts',
    'src/app/features/app-shell/layout/header/header.ts',
    'src/app/features/app-shell/components/breadcrumb/breadcrumb.ts',
    'src/app/features/app-shell/providers/layout.providers.ts',
    'src/app/features/app-shell/services/layout.service.ts',
    ...SHELL_STYLES.map((name) => `src/styles/features/${name}.css`),
    ...MODULE_STYLES.map((name) => `src/styles/components/${name}.css`),
    `src/app/features/${PREFERENCE_DESIGN_FEATURE}/${PREFERENCE_DESIGN_FEATURE}.ts`,
    'src/app/core/design-preferences/design-preferences.service.ts',
    'src/app/core/presence/presence.service.ts',
    'src/app/core/session/session.service.ts',
    'src/app/core/http/api-request.ts',
    'src/app/data.providers.ts',
    'src/app/features/home/home.data.ts',
    ...BACKOFFICE_FEATURES.map((feature) => `src/app/features/${feature}/${feature}.ts`),
    ...componentsProfile.requiredFilesFor(SHELL_COMPONENTS),
  ],

  async apply({
    targetDir,
    name,
    prefix,
    language,
    layout = 'floating-wide',
  }: AppShellProject): Promise<void> {
    const start = await startOf(targetDir, language);
    // Plan every edit first: a file that does not have the expected shape stops the stage before anything is written.
    await planEdits(targetDir, start, language);

    // The blueprints go first: they refuse to overwrite (a feature of the same name, for example) before anything else
    // has been written.
    await copyBlueprint({
      source: join(BLUEPRINTS_ROOT, 'app-shell'),
      target: targetDir,
      variables: { PROJECT_NAME: name, PREFIX: prefix },
      language,
      transform: (text, file) =>
        file === 'src/app/core/design-preferences/layout-modes.ts'
          ? text.replace(
              "DEFAULT_LAYOUT_MODE: LayoutModeId = 'floating-wide'",
              `DEFAULT_LAYOUT_MODE: LayoutModeId = '${layout}'`,
            )
          : text,
    });
    await copyBlueprint({
      source: join(BLUEPRINTS_ROOT, 'backoffice'),
      target: targetDir,
      variables: { PROJECT_NAME: name, PREFIX: prefix },
      language,
      ...(start.fresh
        ? { overwrite: [APP_ROUTES, TREE, ...HOME_FILES] }
        : { exclude: keptFiles(start) }),
    });
    // The home of a project that only has the structure (`sa add architecture`) lacks the routes the architecture writes.
    if (start.home === 'none') {
      const routes = await readFile(join(ARCHITECTURE, `${HOME_ROUTES_FILE}.tpl`), 'utf8');
      const catalog = await catalogFor(BLUEPRINTS_ROOT, ARCHITECTURE, language);
      await writeFile(join(targetDir, HOME_ROUTES_FILE), translate(routes, catalog));
    }
    await componentsProfile.apply({ targetDir, name, prefix, language, set: SHELL_COMPONENTS });
    // Planned again: the components have added their own stylesheets to `styles.css` meanwhile.
    await writeEdits(await planEdits(targetDir, start, language));
    await refreshGeneratedReadmes(targetDir, language);
  },

  /** The files `apply` would create and change, recorded in `files` without writing anything. */
  async plan(files: FilePlan, language: Language = 'es'): Promise<void> {
    for (const file of [STYLES, APP, APP_CONFIG, INDEX_HTML, PACKAGE_JSON, ANGULAR_JSON])
      await files.edit(file);
    if (await files.exists(PNPM_WORKSPACE)) await files.edit(PNPM_WORKSPACE);
    await files.blueprint(join(BLUEPRINTS_ROOT, 'app-shell'));
    const start = await startOf(files.targetDir, language);
    await files.blueprint(join(BLUEPRINTS_ROOT, 'backoffice'), start.fresh ? [] : keptFiles(start));
    if (!start.fresh) for (const file of [APP_ROUTES, TREE]) await files.edit(file);
    if (!(await files.exists(HOME_ROUTES_FILE)) && start.home === 'none') {
      await files.write(HOME_ROUTES_FILE);
    }
    await componentsProfile.plan(files, SHELL_COMPONENTS);
    await planGeneratedReadmes(files, { components: true, styles: true });
  },
};

async function planEdits(
  targetDir: string,
  { fresh, home }: ProjectStart,
  language: Language,
): Promise<PlannedEdit[]> {
  return [
    await planEdit(targetDir, STYLES, (text) =>
      addComponentStyles(addFeatureStyles(text, SHELL_STYLES), MODULE_STYLES),
    ),
    await planEdit(targetDir, APP, (text) =>
      addToastHost(
        addComponentProvider(
          text,
          'App',
          '...provideLayout(APP_NAVIGATION, SidebarStatus.EXPANDED)',
          [
            { module: '@features/app-shell/providers/layout.providers', names: ['provideLayout'] },
            { module: '@features/app-shell/navigation/navigation.data', names: ['APP_NAVIGATION'] },
            {
              module: '@features/app-shell/layout/enums/sidebar-status.enum',
              names: ['SidebarStatus'],
            },
          ],
        ),
        'App',
      ),
    ),
    // A root component with its template in a file gets the toasts there.
    ...((await readFile(join(targetDir, APP), 'utf8').catch(() => '')).includes('templateUrl') &&
    (await pathExists(join(targetDir, APP_TEMPLATE)))
      ? [
          await planEdit(targetDir, APP_TEMPLATE, (text) =>
            text.includes('<sa-toast') ? text : `${text.trimEnd()}\n${TOAST_HOST}\n`,
          ),
        ]
      : []),
    await planEdit(targetDir, INDEX_HTML, (text) =>
      addToHead(setDocumentLanguage(text, language), THEME_INIT, [
        localized(
          language,
          '<!-- Corre antes del primer pintado: así al recargar en oscuro no destella en claro. -->',
          '<!-- Runs before the first paint, so reloading in dark mode does not flash light. -->',
        ),
        `<script src="${THEME_INIT}"></script>`,
      ]),
    ),
    await planEdit(targetDir, APP_CONFIG, (text) =>
      [
        {
          expression: 'provideDesignPreferences()',
          module: '@core/design-preferences/design-preferences.providers',
          name: 'provideDesignPreferences',
        },
        {
          expression: 'provideSampleData()',
          module: './data.providers',
          name: 'provideSampleData',
        },
        {
          expression: 'provideSessionStart()',
          module: '@core/session/session.providers',
          name: 'provideSessionStart',
        },
      ].reduce(
        (current, { expression, module, name }) =>
          addProvider(current, expression, [{ module, names: [name] }]),
        text,
      ),
    ),
    await planEdit(targetDir, PACKAGE_JSON, (text) => addDependencies(text, BACKOFFICE_PACKAGES)),
    await planEdit(targetDir, ANGULAR_JSON, (text) =>
      setServePort(
        setApplicationBudgets(
          addBuildOptions(text, { assets: [PDF_WORKER], allowedCommonJsDependencies: COMMONJS }),
        ),
        SERVE_PORTS.backoffice,
      ),
    ),
    // With pnpm, the install script of core-js (from jsPDF) is acknowledged so `pnpm install` does not stop on it.
    ...((await pathExists(join(targetDir, PNPM_WORKSPACE)))
      ? [await planEdit(targetDir, PNPM_WORKSPACE, (text) => addIgnoredBuilds(text, ['core-js']))]
      : []),
    // A project of its own keeps its routes and navigation: the modules are added to them.
    ...(fresh
      ? []
      : [
          await planEdit(targetDir, APP_ROUTES, (text) =>
            addLoginRoute(
              addRoutes(
                wrapRoutesInLayout(text, LAYOUT),
                home === 'unrouted' ? MODULE_ROUTES : [HOME_ROUTE, ...MODULE_ROUTES],
              ),
              localized(language, 'Iniciar sesión', 'Sign in'),
            ),
          ),
          await planEdit(targetDir, TREE, (text) =>
            addNavigationGroups(
              text,
              home === 'none'
                ? [homeGroup(language), ...moduleGroups(language)]
                : moduleGroups(language),
            ),
          ),
        ]),
  ];
}

/** What the backoffice brings and a project of its own keeps as it has it. */
const keptFiles = ({ home }: ProjectStart): string[] => [
  APP_ROUTES,
  TREE,
  ROBOTS,
  ...(home === 'none' ? [] : [...HOME_FILES, HOME_DATA]),
];

interface ProjectStart {
  /** Nothing of the developer's yet: the routes, the navigation and the home are replaced by the ones of the backoffice. */
  fresh: boolean;
  /** The home a project of its own has: `none` gets the one of the backoffice, and one without a routes file gets no route. */
  home: 'none' | 'routed' | 'unrouted';
}

/**
 * Whether the project is still as the starter wrote it: a menu with at most its home, no other route, and the home of
 * the architecture unchanged. Anything the developer wrote makes it a project of its own, which keeps its routes,
 * navigation and home: the modules are added to them.
 */
async function startOf(targetDir: string, language: Language): Promise<ProjectStart> {
  const read = (file: string) => readFile(join(targetDir, file), 'utf8').catch(() => '');
  const items = (await read(TREE))
    .split('\n')
    .filter((line) => !line.trim().startsWith('//') && /\bid: '/.test(line));
  const present: string[] = [];
  for (const file of [...HOME_FILES, HOME_DATA]) {
    if (await pathExists(join(targetDir, file))) present.push(file);
  }
  // A project that is only being planned (`sa new --dry-run`) has no routes on disk yet.
  const routes = await read(APP_ROUTES);
  const ownRoutes = routes !== '' && hasOwnRoutes(routes);
  const pristine = await Promise.all(present.map((file) => isPristine(targetDir, file, language)));
  return {
    fresh: items.length <= 1 && pristine.every(Boolean) && !ownRoutes,
    home:
      present.length === 0 ? 'none' : present.includes(HOME_ROUTES_FILE) ? 'routed' : 'unrouted',
  };
}

/** The spaces and trailing commas a formatter may have changed since the file was written. */
const unformatted = (text: string): string => text.replace(/\s+/g, '').replace(/,(?=[)\]}])/g, '');

/**
 * True when the file is the one of the architecture's blueprint, whatever the project name
 * and the prefix were when it was generated
 * (`sa add app-shell` knows the package name, `sa new` the name typed).
 */
async function isPristine(targetDir: string, file: string, language: Language): Promise<boolean> {
  const source = join(ARCHITECTURE, file);
  const template = await readFile(file.endsWith('.ts') ? `${source}.tpl` : source, 'utf8').catch(
    () => undefined,
  );
  if (template === undefined) return false;
  const anyName = '\u0000';
  const catalog = await catalogFor(BLUEPRINTS_ROOT, source, language);
  const variables = { PROJECT_NAME: anyName, PREFIX: anyName };
  const pattern = unformatted(renderTemplate(translate(template, catalog), variables))
    .replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
    .replaceAll(anyName, '.*?');
  const current = await readFile(join(targetDir, file), 'utf8');
  return new RegExp(`^${pattern}$`).test(unformatted(current));
}
