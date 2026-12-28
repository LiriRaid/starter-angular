import { readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { BACKOFFICE_COMPONENT_IDS } from '../../config/components.js';
import { BLUEPRINTS_ROOT, copyBlueprint } from '../blueprint.js';
import { componentsProfile } from '../components/components.js';
import { addBuildOptions, setApplicationBudgets, type AssetEntry } from '../edits/angular-json.js';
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
  addProvider,
  addRoutes,
  addToastHost,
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
const HOME_FILES = ['home.ts', 'home.html', 'home.css', 'home.spec.ts'].map(
  (file) => `src/app/features/home/${file}`,
);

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
  ['home', 'home', 'HOME_ROUTES'],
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

/** The menu of the modules, for a project whose navigation is its own (`sa add app-shell`). */
const MODULE_GROUPS: readonly NavigationGroupSpec[] = [
  {
    label: 'Administración',
    items: [
      { id: 'metrics', title: 'Métricas', icon: 'LayoutGrid', link: '/metrics' },
      { id: 'notifications', title: 'Notificaciones', icon: 'Bell', link: '/notifications' },
      { id: 'users', title: 'Usuarios', icon: 'Users', link: '/users' },
      { id: 'roles', title: 'Roles', icon: 'ShieldCheck', link: '/roles' },
      { id: 'permissions', title: 'Permisos', icon: 'Lock', link: '/permissions' },
      { id: 'orders', title: 'Órdenes', icon: 'Receipt', link: '/orders' },
      { id: 'customers', title: 'Clientes', icon: 'BookUser', link: '/customers' },
    ],
  },
  {
    label: 'Mensajería',
    items: [
      {
        id: 'conversations',
        title: 'Conversaciones',
        icon: 'MessagesSquare',
        link: '/conversations',
      },
      { id: 'mail', title: 'Buzón', icon: 'Mail', link: '/mail' },
    ],
  },
  {
    label: 'Sistema',
    items: [
      { id: 'products', title: 'Productos', icon: 'Tag', link: '/products' },
      { id: 'docs', title: 'Boletín del proyecto', icon: 'FileText', link: '/docs' },
      {
        id: PREFERENCE_DESIGN_FEATURE,
        title: 'Preferencias de Diseño',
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
    layout = 'floating-wide',
  }: AppShellProject): Promise<void> {
    const fresh = await isFresh(targetDir);
    // Plan every edit first: a file that does not have the expected shape stops the stage before anything is written.
    await planEdits(targetDir, fresh);

    // The blueprints go first: they refuse to overwrite (a feature of the same name, for example) before anything else
    // has been written.
    await copyBlueprint({
      source: join(BLUEPRINTS_ROOT, 'app-shell'),
      target: targetDir,
      variables: { PROJECT_NAME: name, PREFIX: prefix },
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
      ...(fresh
        ? { overwrite: [APP_ROUTES, TREE, ...HOME_FILES] }
        : {
            exclude: [
              APP_ROUTES,
              TREE,
              ...HOME_FILES,
              'src/app/features/home/home.data.ts',
              ROBOTS,
            ],
          }),
    });
    await componentsProfile.apply({ targetDir, name, prefix, set: SHELL_COMPONENTS });
    // Planned again: the components have added their own stylesheets to `styles.css` meanwhile.
    await writeEdits(await planEdits(targetDir, fresh));
    await refreshGeneratedReadmes(targetDir);
  },

  /** The files `apply` would create and change, recorded in `files` without writing anything. */
  async plan(files: FilePlan): Promise<void> {
    for (const file of [STYLES, APP, APP_CONFIG, INDEX_HTML, PACKAGE_JSON, ANGULAR_JSON])
      await files.edit(file);
    if (await files.exists(PNPM_WORKSPACE)) await files.edit(PNPM_WORKSPACE);
    await files.blueprint(join(BLUEPRINTS_ROOT, 'app-shell'));
    await files.blueprint(join(BLUEPRINTS_ROOT, 'backoffice'));
    await componentsProfile.plan(files, SHELL_COMPONENTS);
    await planGeneratedReadmes(files, { components: true, styles: true });
  },
};

async function planEdits(targetDir: string, fresh: boolean): Promise<PlannedEdit[]> {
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
      addToHead(setDocumentLanguage(text, 'es'), THEME_INIT, [
        '<!-- Corre antes del primer pintado: así al recargar en oscuro no destella en claro. -->',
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
      setApplicationBudgets(
        addBuildOptions(text, { assets: [PDF_WORKER], allowedCommonJsDependencies: COMMONJS }),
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
            addRoutes(wrapRoutesInLayout(text, LAYOUT), MODULE_ROUTES),
          ),
          await planEdit(targetDir, TREE, (text) => addNavigationGroups(text, MODULE_GROUPS)),
        ]),
  ];
}

/**
 * A project `sa new` just created: its navigation has only the home of the starter routing, so its routes,
 * navigation and home are replaced by the ones of the backoffice. A project with a navigation of its own
 * (`sa add app-shell`) keeps them: the modules are added to its routes and menu, and its home stays.
 */
async function isFresh(targetDir: string): Promise<boolean> {
  const tree = await readFile(join(targetDir, TREE), 'utf8').catch(() => '');
  const items = tree
    .split('\n')
    .filter((line) => !line.trim().startsWith('//') && /\bid: '/.test(line));
  return items.length <= 1;
}
