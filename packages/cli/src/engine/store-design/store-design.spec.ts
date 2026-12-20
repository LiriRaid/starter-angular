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
const STORE_PAGE = 'src/app/features/store-appearance';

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
}, 30_000);

afterEach(async () => {
  await rm(project, { recursive: true, force: true });
}, 30_000);

const read = (file: string): Promise<string> => readFile(join(project, file), 'utf8');
const apply = () => storeDesignProfile.apply({ targetDir: project, name: 'demo', prefix: 'shop' });

describe('store design profile (ADR-0030)', () => {
  it('places ecommerce navigation in the system group before settings', async () => {
    await apply();
    const navigation = await read('src/app/features/app-shell/navigation/navigation.data.ts');
    const system = navigation.indexOf("label: 'Sistema'");
    const appearance = navigation.indexOf("id: 'store-appearance'");
    const library = navigation.indexOf("id: 'image-library'");
    const settings = navigation.indexOf("id: 'settings'");
    expect(system).toBeGreaterThanOrEqual(0);
    expect(appearance).toBeGreaterThan(system);
    expect(library).toBeGreaterThan(appearance);
    expect(settings).toBeGreaterThan(library);
    expect(navigation).toContain("title: 'Ajustes'");
    expect(navigation).toContain("title: 'Usuarios'");
    expect(navigation).toContain("title: 'Documentación'");
    expect(navigation).toContain("link: '/settings/general'");
    expect(await read('src/app/features/settings/settings.html')).toContain('>Ajustes</h1>');
    expect(await read('src/app/features/dashboard/dashboard.html')).toContain('>Panel</h1>');
    expect(await read('src/app/features/users/users.html')).toContain('>Usuarios</h1>');
    expect(await read('src/app/features/home/home.html')).toContain('>Explorar</h2>');
    expect(await read('src/app/features/docs/docs.data.ts')).toContain("title: 'Primeros pasos'");
  });
  it('does not generate the store feature in a normal backoffice', async () => {
    await expect(
      read('src/app/features/store-appearance/store-appearance.routes.ts'),
    ).rejects.toMatchObject({ code: 'ENOENT' });
    expect(await read('src/app/app.routes.ts')).not.toContain('store-appearance.routes');
  });

  it('adds a clearly unconnected image library only to the ecommerce backoffice', async () => {
    await apply();
    expect(await read('src/app/features/image-library/image-library.html')).toContain(
      'cuando conectes el almacenamiento',
    );
    expect(await read('src/app/app.routes.ts')).toContain('image-library.routes');
    expect(await read('src/app/features/app-shell/navigation/navigation.data.ts')).toContain(
      "link: '/image-library'",
    );
  });
  it('brings the contract of the sections, its service, the drag of the cards and the tab', async () => {
    await apply();
    for (const file of storeDesignProfile.requiredFiles) {
      await expect(read(file), file).resolves.toBeTypeOf('string');
    }
    expect(storeDesignProfile.requiredFiles).toContain(
      `${STORE_PAGE}/store-appearance/store-products-editor.ts`,
    );
    expect(storeDesignProfile.requiredFiles).toContain(
      `${STORE_PAGE}/store-appearance/store-products-editor.html`,
    );
    expect(storeDesignProfile.requiredFiles).toContain(
      `${STORE_PAGE}/store-appearance/store-products-editor.spec.ts`,
    );
    expect(await read(`${STORE_PAGE}/store-appearance/store-products-editor.ts`)).toContain(
      "selector: 'shop-store-products-editor'",
    );
    expect(await read(`${STORE_PAGE}/store-appearance/section-fields.html`)).toContain(
      '<shop-store-products-editor',
    );
    expect(await read(`${STORE_PAGE}/tabs/store-appearance-tab.ts`)).toContain(
      "selector: 'shop-store-appearance-tab'",
    );
    expect(await read(`${STORE_PAGE}/tabs/store-appearance-tab.html`)).toContain(
      '<shop-section-fields [section]="section" />',
    );
  });

  it('keeps the ecommerce palette on its own store appearance page', async () => {
    await apply();
    const page = await read(`${PAGE}/preference-design.ts`);
    expect(page).not.toContain("id: 'store-appearance'");
    expect(page).toContain('inject(StorePaletteService);');
    expect(await read('src/app/features/store-appearance/store-appearance.html')).toContain(
      '<shop-store-appearance-tab />',
    );
    const appearance = await read('src/app/features/store-appearance/store-appearance.html');
    expect(appearance).toMatch(
      /<section[^>]*gap-5[^>]*>\s*<header>[\s\S]*?<\/header>\s*<shop-store-appearance-tab\s*\/>\s*<footer/,
    );
    expect(appearance).not.toContain('overflow-y-auto');
    expect(appearance).not.toContain('-mr-4');
    expect(await read('src/app/features/store-appearance/store-appearance.ts')).not.toContain(
      'absolute inset-0',
    );
    const tabStyles = await read(`${STORE_PAGE}/tabs/store-appearance-tab.css`);
    expect(tabStyles).toMatch(
      /@media\s*\(min-width:\s*80rem\)[\s\S]*?div\.store-pane\s*\{[^}]*height:\s*var\(--store-pane-height/s,
    );
    expect(tabStyles).toMatch(
      /div\.store-pane\s*>\s*\.store-pane-scroll\s*\{[^}]*overflow-y:\s*auto/s,
    );
    expect(tabStyles).toMatch(/aside\.store-pane\s*\{[^}]*height:\s*var\(--store-pane-height/s);
    expect(tabStyles).toMatch(
      /div\.store-pane\s*>\s*\.store-pane-scroll::-webkit-scrollbar\s*\{[^}]*width:\s*14px/s,
    );
    expect(tabStyles).toMatch(
      /div\.store-pane\s*>\s*\.store-pane-scroll::-webkit-scrollbar-thumb\s*\{[^}]*border-left:\s*8px solid transparent/s,
    );
    expect(tabStyles).toMatch(/\.store-preview-stage\s*\{[^}]*flex:\s*1/s);
    expect(await read('src/app/features/home/home.html')).not.toContain('gap-10 py-6');
    expect(await read('src/app/features/docs/docs.html')).not.toContain('gap-8 py-6');
    expect(await read('src/app/features/store-appearance/store-appearance.routes.ts')).toContain(
      'STORE_APPEARANCE_ROUTES',
    );
    expect(await read('src/app/app.routes.ts')).toContain('store-appearance.routes');
    expect(await read('src/app/features/app-shell/navigation/navigation.data.ts')).toContain(
      "link: '/store-appearance'",
    );
    expect(await read('src/app/features/preference-design/tabs/theme-tab.ts')).not.toContain(
      'StorePaletteEditor',
    );
    const theme = await read('src/app/features/preference-design/tabs/theme-tab.html');
    expect(theme).toContain('data-theme-settings-container');
    expect(theme).toContain('data-backoffice-palette-group');
    expect(theme).toContain('Paleta de colores para Backoffice');
    expect(theme).not.toContain('<shop-store-palette-editor />');
    expect(await read(`${STORE_PAGE}/store-appearance/store-colors.html`)).toContain(
      '<shop-store-palette-editor />',
    );
    expect(await read('src/app/core/store-design/store-palette.service.ts')).toContain(
      "readonly scope = 'store-appearance'",
    );
  });

  it('never leaves a template marker in what it writes', async () => {
    await apply();
    for (const file of storeDesignProfile.requiredFiles) {
      expect(await read(file), file).not.toContain('__PREFIX__');
    }
  });
});
