import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { writeGeneratedWorkspace } from '../../../tests/helpers/generated-workspace.js';
import { screamingProfile } from '../architectures/screaming.js';
import { FilePlan } from '../plan.js';
import { starterRoutingProfile } from '../routing/starter.js';
import { storefrontProfile } from './storefront.js';

let project: string;

beforeEach(async () => {
  project = await mkdtemp(join(tmpdir(), 'sa-storefront-'));
  await writeGeneratedWorkspace(project, {
    'src/server.ts': 'export const reqHandler = undefined;\n',
    'src/app/app.config.ts': `import { ApplicationConfig } from '@angular/core';
import { provideRouter } from '@angular/router';
import { provideThemeInitializer } from '@core/theme/theme.initializer';
import { routes } from './app.routes';

export const appConfig: ApplicationConfig = {
  providers: [provideRouter(routes), provideThemeInitializer()],
};
`,
  });
  const base = { targetDir: project, name: 'demo', prefix: 'shop' };
  await screamingProfile.apply(base);
  await starterRoutingProfile.apply(base);
});

afterEach(async () => {
  await rm(project, { recursive: true, force: true });
});

const read = (file: string): Promise<string> => readFile(join(project, file), 'utf8');
const apply = () => storefrontProfile.apply({ targetDir: project, prefix: 'shop' });

describe('storefront profile (ADR-0031, ADR-0032)', () => {
  it('brings the sections, the port of the design and a home that draws them', async () => {
    await apply();
    for (const file of storefrontProfile.requiredFiles) {
      await expect(read(file), file).resolves.toBeTypeOf('string');
    }
    expect(await read('src/app/features/home/home.html')).toContain(
      '<shop-store-sections [sections]="store.sections()"',
    );
    expect(await read('src/app/shared/store-sections/store-sections.html')).toContain(
      '@defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted())',
    );
  });

  it('puts the home in / and sends an unknown address back to it', async () => {
    await apply();
    const routes = await read('src/app/app.routes.ts');
    expect(routes).toContain("path: '',\n    loadChildren:");
    expect(routes).toContain("path: '**',\n    redirectTo: ''");
  });

  it('prerenders as the portfolio does: static output, no Node server', async () => {
    await apply();
    const build = JSON.parse(await read('angular.json')).projects.demo.architect.build.options;
    expect(build.outputMode).toBe('static');
    await expect(read('src/server.ts')).rejects.toThrow();
    expect(await read('src/app/app.config.ts')).toContain('provideStorefront()');
    expect(await read('src/index.html')).toContain('html.store-mode-pending shop-root');
  });

  it('plans the same files it writes', async () => {
    const files = new FilePlan(project);
    await storefrontProfile.plan(files);
    const planned = files.files();
    expect(planned).toContainEqual({ path: 'src/server.ts', action: 'remove' });
    expect(planned).toContainEqual({ path: 'src/app/features/home/home.ts', action: 'update' });
    expect(planned).toContainEqual({
      path: 'src/app/core/storefront/storefront.service.ts',
      action: 'create',
    });
  });
});
