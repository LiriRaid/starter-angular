import { rm } from 'node:fs/promises';
import { join } from 'node:path';
import { BLUEPRINTS_ROOT, copyBlueprint } from '../blueprint.js';
import { planEdit, writeEdits } from '../edits/planned.js';
import {
  adaptStorefrontConfig,
  addStoreModeScript,
  toStaticOutput,
  withoutNodeServer,
} from '../edits/storefront.js';
import type { FilePlan } from '../plan.js';
import { storeSectionsProfile } from '../store-sections/store-sections.js';

const BLUEPRINT = join(BLUEPRINTS_ROOT, 'storefront');
const HOME = 'src/app/features/home';
const APP_CONFIG = 'src/app/app.config.ts';
const INDEX_HTML = 'src/index.html';
const SERVER = 'src/server.ts';

/** The files of the architecture and the routing the storefront replaces with its own. */
const REPLACED = [
  'src/app/app.routes.ts',
  `${HOME}/home.ts`,
  `${HOME}/home.html`,
  `${HOME}/home.css`,
  `${HOME}/home.spec.ts`,
];

export interface StorefrontProject {
  targetDir: string;
  prefix: string;
}

/**
 * The storefront of `--ssr-purpose ecommerce` (ADR-0031, ADR-0032): the Starter SSR with the configuration of the
 * maintainer's portfolio (every route prerendered, `outputMode: "static"`, no Node server) and a home that draws the
 * sections of the published design with the pieces the backoffice for an ecommerce previews. The design comes from a
 * port that starts with a sample document; the connection to the API, the cache and the deployment are done in the
 * generated project. A project whose files do not have the shape the edits expect stops before anything is written.
 */
export const storefrontProfile = {
  requiredFiles: [
    ...storeSectionsProfile.requiredFiles,
    'src/app/core/storefront/store-document.ts',
    'src/app/core/storefront/storefront.service.ts',
    'src/app/core/storefront/storefront.providers.ts',
    `${HOME}/home.ts`,
    `${HOME}/home.html`,
  ],

  async apply({ targetDir, prefix }: StorefrontProject): Promise<void> {
    const edits = [
      await planEdit(targetDir, APP_CONFIG, adaptStorefrontConfig),
      await planEdit(targetDir, INDEX_HTML, (text) => addStoreModeScript(text, prefix)),
      await planEdit(targetDir, 'angular.json', toStaticOutput),
      await planEdit(targetDir, 'package.json', withoutNodeServer),
    ];
    await storeSectionsProfile.apply({ targetDir, prefix });
    await copyBlueprint({
      source: BLUEPRINT,
      target: targetDir,
      variables: { PREFIX: prefix },
      overwrite: REPLACED,
    });
    await writeEdits(edits);
    await rm(join(targetDir, SERVER), { force: true });
  },

  async plan(files: FilePlan): Promise<void> {
    for (const file of [APP_CONFIG, INDEX_HTML, 'angular.json', 'package.json']) {
      await files.edit(file);
    }
    await storeSectionsProfile.plan(files);
    await files.blueprint(BLUEPRINT);
    await files.remove(SERVER);
  },
};
