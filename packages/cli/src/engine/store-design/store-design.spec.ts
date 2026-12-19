import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { writeGeneratedWorkspace } from '../../../tests/helpers/generated-workspace.js';
import { appShellProfile } from '../app-shell/app-shell.js';
import { screamingProfile } from '../architectures/screaming.js';
import { componentsProfile } from '../components/components.js';
import { designProfile } from '../design/design.js';
import { starterRoutingProfile } from '../routing/starter.js';
import { storeDesignProfile } from './store-design.js';

const PAGE = 'src/app/features/preference-design';

let project: string;

beforeEach(async () => {
  project = await mkdtemp(join(tmpdir(), 'sa-store-design-'));
  await writeGeneratedWorkspace(project);
  const base = { targetDir: project, name: 'demo', prefix: 'shop' };
  await screamingProfile.apply(base);
  await starterRoutingProfile.apply(base);
  await designProfile.apply(base);
  await componentsProfile.apply({ ...base, set: 'all' });
  await appShellProfile.apply(base);
});

afterEach(async () => {
  await rm(project, { recursive: true, force: true });
});

const read = (file: string): Promise<string> => readFile(join(project, file), 'utf8');
const apply = () => storeDesignProfile.apply({ targetDir: project, name: 'demo', prefix: 'shop' });

describe('store design profile (ADR-0030)', () => {
  it('brings the contract of the sections, its service, the drag of the cards and the tab', async () => {
    await apply();
    for (const file of storeDesignProfile.requiredFiles) {
      await expect(read(file), file).resolves.toBeTypeOf('string');
    }
    expect(storeDesignProfile.requiredFiles).toContain(
      `${PAGE}/store-appearance/store-products-editor.ts`,
    );
    expect(storeDesignProfile.requiredFiles).toContain(
      `${PAGE}/store-appearance/store-products-editor.html`,
    );
    expect(storeDesignProfile.requiredFiles).toContain(
      `${PAGE}/store-appearance/store-products-editor.spec.ts`,
    );
    expect(await read(`${PAGE}/store-appearance/store-products-editor.ts`)).toContain(
      "selector: 'shop-store-products-editor'",
    );
    expect(await read(`${PAGE}/store-appearance/section-fields.html`)).toContain(
      '<shop-store-products-editor',
    );
    expect(await read(`${PAGE}/tabs/store-appearance-tab.ts`)).toContain(
      "selector: 'shop-store-appearance-tab'",
    );
    expect(await read(`${PAGE}/tabs/store-appearance-tab.html`)).toContain(
      '<shop-section-fields [section]="section" />',
    );
  });

  it('puts the tab of the store next to the one of the backoffice in the page', async () => {
    await apply();
    const page = await read(`${PAGE}/preference-design.ts`);
    expect(page).toContain("label: 'Apariencia para Backoffice'");
    expect(page).toContain("label: 'Apariencia para Ecommerce'");
    expect(page).toContain("import { StoreAppearanceTab } from './tabs/store-appearance-tab';");
    expect(page).toContain('inject(StorePaletteService);');
    expect(await read(`${PAGE}/preference-design.html`)).toContain('<shop-store-appearance-tab />');
    expect(await read('src/app/features/preference-design/tabs/theme-tab.ts')).toContain(
      "import { StorePaletteEditor } from '../store-appearance/store-palette-editor';",
    );
    expect(await read('src/app/features/preference-design/tabs/theme-tab.ts')).toContain(
      'imports: [ColorSwatches, ModeSwitch, PaletteEditor, SaButton, SaDivider, StorePaletteEditor]',
    );
    const theme = await read('src/app/features/preference-design/tabs/theme-tab.html');
    expect(theme).toContain('data-theme-settings-container');
    expect(theme).toContain('data-backoffice-palette-group');
    expect(theme).toContain('Paleta de colores para Backoffice');
    expect(theme).toContain('<shop-store-palette-editor />');
    expect(theme).toContain(
      '<sa-divider class="!my-0 !px-0" data-store-palette-divider />\n    <shop-store-palette-editor />',
    );
    expect(theme.indexOf('data-mode-group')).toBeLessThan(
      theme.indexOf('data-store-palette-divider'),
    );
    expect(theme.indexOf('data-store-palette-divider')).toBeLessThan(
      theme.indexOf('<shop-store-palette-editor />'),
    );
    expect(await read(`${PAGE}/preference-design.spec.ts`)).toContain(
      "'Apariencia para Backoffice', 'Apariencia para Ecommerce', 'Tema', 'UI', 'Otros'",
    );
  });

  it('never leaves a template marker in what it writes', async () => {
    await apply();
    for (const file of storeDesignProfile.requiredFiles) {
      expect(await read(file), file).not.toContain('__PREFIX__');
    }
  });
});
