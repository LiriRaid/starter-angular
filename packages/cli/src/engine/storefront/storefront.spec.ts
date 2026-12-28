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
  const base = { targetDir: project, name: 'demo', prefix: 'shop', language: 'es' as const };
  await screamingProfile.apply(base);
  await starterRoutingProfile.apply(base);
});

afterEach(async () => {
  await rm(project, { recursive: true, force: true });
});

const read = (file: string): Promise<string> => readFile(join(project, file), 'utf8');
const apply = () =>
  storefrontProfile.apply({ targetDir: project, name: 'Shop', prefix: 'shop', language: 'es' });

describe('storefront profile (ADR-0031, ADR-0032, ADR-0035)', () => {
  it('brings the whole store: the pages of the design, the product, the cart, the account and the chat', async () => {
    await apply();
    for (const file of storefrontProfile.requiredFiles) {
      await expect(read(file), file).resolves.toBeTypeOf('string');
    }
    expect(await read('src/app/features/home/home.html')).toContain(
      '<shop-store-sections [sections]="sections()"',
    );
    // Every domain starts with the sample data and names the endpoints of its HTTP adapter.
    const data = await read('src/app/data.providers.ts');
    expect(data).toContain('{ provide: CatalogSource, useClass: InMemoryCatalogSource }');
    expect(data).toContain('{ provide: OrdersService, useClass: HttpOrdersService }');
    expect(await read('src/app/shared/storefront/store-site.ts')).toContain(
      "export const SITE_NAME = 'Shop';",
    );
    expect(await read('src/app/app.ts')).toContain("selector: 'shop-root'");
    expect(await read('src/app/shared/store-sections/store-sections.html')).toContain(
      'when preview() || entry.eager;',
    );
  });

  it('sends / to the home page, mounts every page of the design and prerenders what is public', async () => {
    await apply();
    const routes = await read('src/app/app.routes.ts');
    expect(routes).toContain(
      "{ path: '', pathMatch: 'full', redirectTo: () => inject(Router).parseUrl('/home') }",
    );
    expect(routes).toContain(
      "{ path: ':page', loadChildren: () => import('@features/home/home.routes').then((m) => m.HOME_ROUTES) }",
    );
    const server = await read('src/app/app.routes.server.ts');
    expect(server).toContain("path: 'product/:id',\n    renderMode: RenderMode.Prerender,");
    expect(server).toContain('.map((path) => ({ path, renderMode: RenderMode.Client }) as const)');
  });

  it('prerenders as the portfolio does: static output, no Node server', async () => {
    await apply();
    const build = JSON.parse(await read('angular.json')).projects.demo.architect.build.options;
    expect(build.outputMode).toBe('static');
    await expect(read('src/server.ts')).rejects.toThrow();
    expect(await read('src/app/app.config.ts')).toContain('provideStorefront()');
    const html = await read('src/index.html');
    expect(html).toContain('<html lang="es">');
    expect(html).toContain('<script src="/assets/store-theme-init.js"></script>');
    expect(await read('src/styles.css')).toContain(
      "@import './app/shared/store-sections/store-modes.css';",
    );
  });

  it('plans the same files it writes', async () => {
    const files = new FilePlan(project);
    await storefrontProfile.plan(files);
    const planned = files.files();
    expect(planned).toContainEqual({ path: 'src/server.ts', action: 'remove' });
    expect(planned).toContainEqual({ path: 'src/app/features/home/home.ts', action: 'update' });
    expect(planned).toContainEqual({
      path: 'src/app/shared/storefront/storefront.service.ts',
      action: 'create',
    });
    expect(planned).toContainEqual({ path: 'src/app/app.spec.ts', action: 'remove' });
  });
});
