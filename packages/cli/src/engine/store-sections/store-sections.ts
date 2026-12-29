import type { Language } from '../../config/schema.js';
import { join } from 'node:path';
import { BLUEPRINTS_ROOT, copyBlueprint } from '../blueprint.js';
import type { FilePlan } from '../plan.js';

const BLUEPRINT = join(BLUEPRINTS_ROOT, 'store-sections');
const SECTIONS = 'src/app/shared/store-sections';

export interface StoreSectionsProject {
  targetDir: string;
  prefix: string;
  language: Language;
}

/**
 * The sections of the home of a store (ADR-0031): the contract of the design in `shared/store-design` and one component
 * per type in `shared/store-sections`, with the list that draws them. The backoffice for an ecommerce and the storefront
 * get the same files, so what the backoffice previews is what the store shows.
 */
export const storeSectionsProfile = {
  requiredFiles: [
    'src/app/shared/store-design/store-design.ts',
    'src/app/shared/store-design/store-theme.ts',
    'src/app/shared/store-design/store-pages.ts',
    `${SECTIONS}/store-sections.ts`,
    `${SECTIONS}/store-sections.html`,
    `${SECTIONS}/store-header-section.ts`,
    `${SECTIONS}/section-content.ts`,
  ],

  async apply({ targetDir, prefix, language }: StoreSectionsProject): Promise<void> {
    await copyBlueprint({
      source: BLUEPRINT,
      target: targetDir,
      variables: { PREFIX: prefix },
      language,
    });
  },

  async plan(files: FilePlan): Promise<void> {
    await files.blueprint(BLUEPRINT);
  },
};
