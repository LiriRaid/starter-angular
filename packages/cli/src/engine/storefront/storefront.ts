import type { Language } from '../../config/schema.js';
import { rm } from 'node:fs/promises';
import { join } from 'node:path';
import { BLUEPRINTS_ROOT, copyBlueprint } from '../blueprint.js';
import { SERVE_PORTS, setApplicationBudgets, setServePort } from '../edits/angular-json.js';
import { pathExists } from '../fs.js';
import { planEdit, writeEdits } from '../edits/planned.js';
import {
  adaptStorefrontConfig,
  addStorefrontHead,
  addStoreStyles,
  toStaticOutput,
  withoutInlinedCss,
  withoutNodeServer,
} from '../edits/storefront.js';
import type { FilePlan } from '../plan.js';
import { storeSectionsProfile } from '../store-sections/store-sections.js';

const BLUEPRINT = join(BLUEPRINTS_ROOT, 'storefront');
const HOME = 'src/app/features/home';
const APP_CONFIG = 'src/app/app.config.ts';
const INDEX_HTML = 'src/index.html';
const STYLES = 'src/styles.css';
const SERVER = 'src/server.ts';
const VSCODE_LAUNCH = '.vscode/launch.json';

/** The files of the architecture, the routing and the SSR starter the storefront replaces with its own. */
const REPLACED = [
  'src/app/app.routes.ts',
  'src/app/app.routes.server.ts',
  'src/app/app.ts',
  `${HOME}/home.ts`,
  `${HOME}/home.html`,
  `${HOME}/home.css`,
  `${HOME}/home.spec.ts`,
  `${HOME}/home.routes.ts`,
];

/** What the SSR starter's home brought and the storefront does not use: its details and the spec of the old root. */
const OBSOLETE = ['src/app/app.spec.ts', `${HOME}/home-details`];

export interface StorefrontProject {
  targetDir: string;
  name: string;
  prefix: string;
  language: Language;
}

/**
 * The storefront of `--ssr-purpose ecommerce` (ADR-0031, ADR-0032, ADR-0035): the Starter SSR with the configuration of
 * the maintainer's portfolio (public routes prerendered, `outputMode: "static"`, no Node server) and the whole
 * store: the pages of the published design, product and brand pages, cart, checkout, account and chat. Every domain
 * sits behind a port with stateful sample data (`data.providers.ts`) and an HTTP adapter that names the endpoints it
 * expects; the connection to the API, the cache and the deployment are done in the generated project. A project whose
 * files do not have the shape the edits expect stops before anything is written.
 */
export const storefrontProfile = {
  requiredFiles: [
    ...storeSectionsProfile.requiredFiles,
    'src/styles/store-scrollbar-styles.css',
    'src/app/data.providers.ts',
    'src/app/core/http/api-request.ts',
    'src/app/shared/storefront/store-document.ts',
    'src/app/shared/storefront/storefront.service.ts',
    'src/app/shared/storefront/storefront.providers.ts',
    'src/app/shared/catalog/catalog.service.ts',
    'src/app/shared/cart/cart.service.ts',
    'src/app/shared/account/account.service.ts',
    'src/app/shared/orders/orders.service.ts',
    'src/app/features/chat/services/chat.service.ts',
    'src/app/features/product/product.ts',
    'src/app/features/checkout/checkout.ts',
    `${HOME}/home.ts`,
    `${HOME}/home.html`,
  ],

  async apply({ targetDir, name, prefix, language }: StorefrontProject): Promise<void> {
    const edits = [
      await planEdit(targetDir, APP_CONFIG, adaptStorefrontConfig),
      await planEdit(targetDir, INDEX_HTML, (text) => addStorefrontHead(text, name, language)),
      await planEdit(targetDir, 'angular.json', (text) =>
        setServePort(
          setApplicationBudgets(withoutInlinedCss(toStaticOutput(text))),
          SERVE_PORTS.storefront,
        ),
      ),
      await planEdit(targetDir, 'package.json', withoutNodeServer),
      // The debugger of the editor opens the port `ng serve` uses.
      ...((await pathExists(join(targetDir, VSCODE_LAUNCH)))
        ? [
            await planEdit(targetDir, VSCODE_LAUNCH, (text) =>
              text.replace('http://localhost:4200', `http://localhost:${SERVE_PORTS.storefront}`),
            ),
          ]
        : []),
    ];
    await storeSectionsProfile.apply({ targetDir, prefix, language });
    await copyBlueprint({
      source: BLUEPRINT,
      target: targetDir,
      variables: { PROJECT_NAME: name, PREFIX: prefix },
      language,
      overwrite: REPLACED,
    });
    await writeEdits(edits);
    // Planned after the components: they add their own stylesheets to `styles.css`.
    await writeEdits([await planEdit(targetDir, STYLES, (text) => addStoreStyles(text, language))]);
    await rm(join(targetDir, SERVER), { force: true });
    for (const path of OBSOLETE) await rm(join(targetDir, path), { recursive: true, force: true });
  },

  async plan(files: FilePlan): Promise<void> {
    for (const file of [APP_CONFIG, INDEX_HTML, STYLES, 'angular.json', 'package.json']) {
      await files.edit(file);
    }
    if (await files.exists(VSCODE_LAUNCH)) await files.edit(VSCODE_LAUNCH);
    await storeSectionsProfile.plan(files);
    await files.blueprint(BLUEPRINT);
    await files.remove(SERVER);
    for (const path of OBSOLETE) await files.remove(path);
  },
};
