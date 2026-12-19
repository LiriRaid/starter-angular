import { join } from 'node:path';
import { RuntimeError } from '../../errors.js';
import { BLUEPRINTS_ROOT, copyBlueprint } from '../blueprint.js';
import { pathExists } from '../fs.js';
import type { FilePlan } from '../plan.js';
import { planEdit, writeEdits } from '../edits/planned.js';
import { addComponentImport, addNavigationItem, addRoutes } from '../edits/typescript.js';
import {
  addStorePaletteToThemeTab,
  initializeStorePaletteOnPreferencesPage,
} from '../edits/store-design.js';
import { storeSectionsProfile } from '../store-sections/store-sections.js';

const PAGE = 'src/app/features/preference-design';
const STORE_PAGE = 'src/app/features/store-appearance';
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
    'src/app/features/store-appearance/store-appearance.ts',
    'src/app/features/store-appearance/store-appearance.html',
    'src/app/features/store-appearance/store-appearance.routes.ts',
    'src/app/features/image-library/image-library.ts',
    'src/app/features/image-library/image-library.html',
    'src/app/features/image-library/image-library.routes.ts',
    'src/app/features/preference-design/tabs/theme-tab.ts',
    'src/app/features/preference-design/tabs/theme-tab.html',
    'src/app/core/store-design/store-design.service.ts',
    'src/app/core/media/media-uploader.ts',
    'src/app/core/media/prepare-image.ts',
    'src/app/shared/utils/card-drag-reorder.ts',
    `${STORE_PAGE}/tabs/store-appearance-tab.ts`,
    `${STORE_PAGE}/tabs/store-appearance-tab.html`,
    `${STORE_PAGE}/store-appearance/section-fields.ts`,
    `${STORE_PAGE}/store-appearance/store-preview.ts`,
    `${STORE_PAGE}/store-appearance/section-items-editor.ts`,
    `${STORE_PAGE}/store-appearance/store-products-editor.ts`,
    `${STORE_PAGE}/store-appearance/store-products-editor.html`,
    `${STORE_PAGE}/store-appearance/store-products-editor.spec.ts`,
    `${STORE_PAGE}/store-appearance/image-field.ts`,
    `${STORE_PAGE}/store-appearance/image-tile.ts`,
    `${STORE_PAGE}/store-appearance/store-colors.ts`,
    `${STORE_PAGE}/store-appearance/store-color-select.ts`,
    'src/app/core/store-design/store-palette.service.ts',
    'src/app/core/store-design/store-palette.service.spec.ts',
    `${STORE_PAGE}/store-appearance/store-palette-editor.ts`,
    `${STORE_PAGE}/store-appearance/store-palette-editor.html`,
    `${STORE_PAGE}/store-appearance/store-palette-editor.spec.ts`,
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
      await planEdit(targetDir, `${PAGE_FILE}.ts`, initializeStorePaletteOnPreferencesPage),
      await planEdit(targetDir, 'src/app/app.routes.ts', (text) =>
        addRoutes(text, [
          {
            path: 'store-appearance',
            lazy: {
              file: '@features/store-appearance/store-appearance.routes',
              exportName: 'STORE_APPEARANCE_ROUTES',
            },
          },
          {
            path: 'image-library',
            lazy: {
              file: '@features/image-library/image-library.routes',
              exportName: 'IMAGE_LIBRARY_ROUTES',
            },
          },
        ]),
      ),
      await planEdit(
        targetDir,
        'src/app/features/app-shell/navigation/navigation.data.ts',
        (text) =>
          addNavigationItem(
            addNavigationItem(text, {
              id: 'store-appearance',
              title: 'Apariencia Ecommerce',
              icon: 'Palette',
              link: '/store-appearance',
            }),
            {
              id: 'image-library',
              title: 'Biblioteca de imágenes',
              icon: 'Image',
              link: '/image-library',
            },
          ),
      ),
      await planEdit(targetDir, 'src/app/features/preference-design/tabs/theme-tab.ts', (text) =>
        addComponentImport(
          text,
          'ThemeTab',
          'StorePaletteEditor',
          '@features/store-appearance/store-appearance/store-palette-editor',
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
    await files.edit('src/app/app.routes.ts');
    await files.edit('src/app/features/app-shell/navigation/navigation.data.ts');
    await files.edit('src/app/features/preference-design/tabs/theme-tab.ts');
    await files.edit('src/app/features/preference-design/tabs/theme-tab.html');
    await storeSectionsProfile.plan(files);
    await files.blueprint(BLUEPRINT);
  },
};
