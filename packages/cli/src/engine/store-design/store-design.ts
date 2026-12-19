import { join } from 'node:path';
import { RuntimeError } from '../../errors.js';
import { BLUEPRINTS_ROOT, copyBlueprint } from '../blueprint.js';
import { pathExists } from '../fs.js';
import type { FilePlan } from '../plan.js';
import { planEdit, writeEdits } from '../edits/planned.js';
import { addComponentImport } from '../edits/typescript.js';
import {
  addStoreTabToPageClass,
  addStoreTabToPageSpec,
  addStoreTabToPageTemplate,
  addStorePaletteToThemeTab,
  initializeStorePaletteOnPreferencesPage,
} from '../edits/store-design.js';
import { storeSectionsProfile } from '../store-sections/store-sections.js';

const PAGE = 'src/app/features/preference-design';
const PAGE_FILE = `${PAGE}/preference-design`;
const BLUEPRINT = join(BLUEPRINTS_ROOT, 'store-design');

export interface StoreDesignProject {
  targetDir: string;
  name: string;
  prefix: string;
}

/**
 * The design of the store in a backoffice for ecommerce (ADR-0030): the sections of its home (`storeSectionsProfile`), the
 * service that edits them inside the design preferences document, and the tab Apariencia para Ecommerce next to the
 * one of the backoffice, with the cards to drag and the live preview. The page of the application shell must be there:
 * a page the developer rewrote stops the stage before anything is written.
 */
export const storeDesignProfile = {
  requiredFiles: [
    ...storeSectionsProfile.requiredFiles,
    'src/app/features/preference-design/tabs/theme-tab.ts',
    'src/app/features/preference-design/tabs/theme-tab.html',
    'src/app/core/store-design/store-design.service.ts',
    'src/app/core/media/media-uploader.ts',
    'src/app/core/media/prepare-image.ts',
    'src/app/shared/utils/card-drag-reorder.ts',
    `${PAGE}/tabs/store-appearance-tab.ts`,
    `${PAGE}/tabs/store-appearance-tab.html`,
    `${PAGE}/store-appearance/section-fields.ts`,
    `${PAGE}/store-appearance/store-preview.ts`,
    `${PAGE}/store-appearance/section-items-editor.ts`,
    `${PAGE}/store-appearance/store-products-editor.ts`,
    `${PAGE}/store-appearance/store-products-editor.html`,
    `${PAGE}/store-appearance/store-products-editor.spec.ts`,
    `${PAGE}/store-appearance/image-field.ts`,
    `${PAGE}/store-appearance/image-tile.ts`,
    `${PAGE}/store-appearance/store-colors.ts`,
    `${PAGE}/store-appearance/store-color-select.ts`,
    'src/app/core/store-design/store-palette.service.ts',
    'src/app/core/store-design/store-palette.service.spec.ts',
    `${PAGE}/store-appearance/store-palette-editor.ts`,
    `${PAGE}/store-appearance/store-palette-editor.html`,
    `${PAGE}/store-appearance/store-palette-editor.spec.ts`,
  ],

  async apply({ targetDir, name, prefix }: StoreDesignProject): Promise<void> {
    if (!(await pathExists(join(targetDir, `${PAGE_FILE}.ts`)))) {
      throw new RuntimeError(
        `The design preferences page (${PAGE}) is not in this project: the design of the store goes in it.`,
      );
    }
    for (const file of [
      'src/app/features/preference-design/tabs/theme-tab.ts',
      'src/app/features/preference-design/tabs/theme-tab.html',
    ]) {
      if (!(await pathExists(join(targetDir, file))))
        throw new RuntimeError(
          `The theme tab (${file}) is not in this project: the ecommerce palette belongs there.`,
        );
    }
    const planned = [
      await planEdit(targetDir, `${PAGE_FILE}.ts`, (text) =>
        initializeStorePaletteOnPreferencesPage(addStoreTabToPageClass(text)),
      ),
      await planEdit(targetDir, `${PAGE_FILE}.html`, (text) =>
        addStoreTabToPageTemplate(text, prefix),
      ),
      ...((await pathExists(join(targetDir, `${PAGE_FILE}.spec.ts`)))
        ? [await planEdit(targetDir, `${PAGE_FILE}.spec.ts`, addStoreTabToPageSpec)]
        : []),
      await planEdit(targetDir, 'src/app/features/preference-design/tabs/theme-tab.ts', (text) =>
        addComponentImport(
          text,
          'ThemeTab',
          'StorePaletteEditor',
          '../store-appearance/store-palette-editor',
        ),
      ),
      await planEdit(targetDir, 'src/app/features/preference-design/tabs/theme-tab.html', (text) =>
        addStorePaletteToThemeTab(text, prefix),
      ),
    ];
    await storeSectionsProfile.apply({ targetDir, prefix });
    await copyBlueprint({
      source: BLUEPRINT,
      target: targetDir,
      variables: { PROJECT_NAME: name, PREFIX: prefix },
    });
    await writeEdits(planned);
  },

  async plan(files: FilePlan): Promise<void> {
    await files.edit(`${PAGE_FILE}.ts`);
    await files.edit(`${PAGE_FILE}.html`);
    if (await files.exists(`${PAGE_FILE}.spec.ts`)) await files.edit(`${PAGE_FILE}.spec.ts`);
    await files.edit('src/app/features/preference-design/tabs/theme-tab.ts');
    await files.edit('src/app/features/preference-design/tabs/theme-tab.html');
    await storeSectionsProfile.plan(files);
    await files.blueprint(BLUEPRINT);
  },
};
