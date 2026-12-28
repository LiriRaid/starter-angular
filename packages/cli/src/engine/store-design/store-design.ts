import { localized } from '../translate.js';
import type { Language } from '../../config/schema.js';
import { join } from 'node:path';
import { RuntimeError } from '../../errors.js';
import { BLUEPRINTS_ROOT, copyBlueprint } from '../blueprint.js';
import { pathExists } from '../fs.js';
import type { FilePlan } from '../plan.js';
import { planEdit, writeEdits } from '../edits/planned.js';
import { addNavigationItem, addProvider, addRoutes } from '../edits/typescript.js';
import { initializeStorePaletteOnPreferencesPage } from '../edits/store-design.js';
import { storeSectionsProfile } from '../store-sections/store-sections.js';

const PAGE = 'src/app/features/preference-design';
const STORE_PAGE = 'src/app/features/store-appearance';
const PAGE_FILE = `${PAGE}/preference-design`;
const BLUEPRINT = join(BLUEPRINTS_ROOT, 'store-design');

export interface StoreDesignProject {
  targetDir: string;
  name: string;
  prefix: string;
  language: Language;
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
    `${STORE_PAGE}/store-appearance.ts`,
    `${STORE_PAGE}/store-appearance.html`,
    `${STORE_PAGE}/store-appearance.routes.ts`,
    'src/app/features/image-library/image-library.ts',
    'src/app/features/image-library/image-library.routes.ts',
    'src/app/shared/store-design/store-design.service.ts',
    'src/app/shared/store-design/store-palette.service.ts',
    'src/app/shared/store-design/media-folders.ts',
    `${STORE_PAGE}/tabs/store-appearance-tab.ts`,
    `${STORE_PAGE}/store-appearance/section-fields.ts`,
    `${STORE_PAGE}/store-appearance/store-preview.ts`,
    `${STORE_PAGE}/store-appearance/section-items-editor.ts`,
    `${STORE_PAGE}/store-appearance/store-products-editor.ts`,
    `${STORE_PAGE}/store-appearance/store-palette-editor.ts`,
  ],

  async apply({ targetDir, name, prefix, language }: StoreDesignProject): Promise<void> {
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
      // The preview draws the published products, and the image library offers a folder per page of the store.
      await planEdit(targetDir, 'src/app/app.config.ts', (text) =>
        [
          {
            expression:
              '{ provide: STORE_PRODUCTS, useFactory: () => inject(ProductsService).preview }',
            module: '@shared/store-sections/store-products',
            name: 'STORE_PRODUCTS',
            service: ['@shared/products/products.service', 'ProductsService'],
          },
          {
            expression:
              '{ provide: MEDIA_SITE_PAGES, useFactory: () => inject(StoreDesignService).pages }',
            module: '@shared/media-library/media-folder',
            name: 'MEDIA_SITE_PAGES',
            service: ['@shared/store-design/store-design.service', 'StoreDesignService'],
          },
        ].reduce(
          (current, { expression, module, name, service }) =>
            addProvider(current, expression, [
              { module: '@angular/core', names: ['inject'] },
              { module, names: [name] },
              { module: service[0]!, names: [service[1]!] },
            ]),
          text,
        ),
      ),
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
              title: localized(language, 'Apariencia Ecommerce', 'Ecommerce appearance'),
              icon: 'Palette',
              link: '/store-appearance',
              group: localized(language, 'Sistema', 'System'),
              beforeId: 'preference-design',
            }),
            {
              id: 'image-library',
              title: localized(language, 'Biblioteca de imágenes', 'Image library'),
              icon: 'Image',
              link: '/image-library',
              group: localized(language, 'Sistema', 'System'),
              beforeId: 'preference-design',
            },
          ),
      ),
    ];
    await storeSectionsProfile.apply({ targetDir, prefix, language });
    await copyBlueprint({
      source: BLUEPRINT,
      target: targetDir,
      variables: { PROJECT_NAME: name, PREFIX: prefix },
      language,
    });
    await writeEdits(planned);
  },

  async plan(files: FilePlan): Promise<void> {
    await files.edit(`${PAGE_FILE}.ts`);
    await files.edit('src/app/app.routes.ts');
    await files.edit('src/app/app.config.ts');
    await files.edit('src/app/features/app-shell/navigation/navigation.data.ts');
    await storeSectionsProfile.plan(files);
    await files.blueprint(BLUEPRINT);
  },
};
