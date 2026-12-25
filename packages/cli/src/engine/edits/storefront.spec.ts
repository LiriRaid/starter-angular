import { describe, expect, it } from 'vitest';
import {
  STORE_MODE_MARKER,
  adaptStorefrontConfig,
  addStoreModeScript,
  toStaticOutput,
  withoutNodeServer,
} from './storefront.js';

/** The build options `ng add @angular/ssr` (Angular CLI 22.3) leaves in angular.json. */
const SSR_ANGULAR_JSON = `{
  "projects": {
    "shop": {
      "architect": {
        "build": {
          "options": {
            "browser": "src/main.ts",
            "server": "src/main.server.ts",
            "outputMode": "server",
            "ssr": {
              "entry": "src/server.ts"
            }
          }
        }
      }
    }
  }
}
`;

const SSR_PACKAGE_JSON = `{
  "name": "shop",
  "scripts": {
    "start": "ng serve",
    "serve:ssr:shop": "node dist/shop/server/server.mjs"
  },
  "dependencies": {
    "@angular/ssr": "^22.3.0",
    "express": "^5.1.0"
  },
  "devDependencies": {
    "@types/express": "^5.0.1"
  }
}
`;

const APP_CONFIG = `import { ApplicationConfig } from '@angular/core';
import { provideThemeInitializer } from '@core/theme/theme.initializer';
import { LUCIDE_ICONS } from '@lucide/angular';

export const appConfig: ApplicationConfig = {
  providers: [
    provideThemeInitializer(),
    { provide: LUCIDE_ICONS, useValue: {} },
  ],
};
`;

describe('storefront edits', () => {
  it('builds every route as static HTML, as the portfolio does, without the Node server entry', () => {
    const config = JSON.parse(toStaticOutput(SSR_ANGULAR_JSON));
    const options = config.projects.shop.architect.build.options;
    expect(options.outputMode).toBe('static');
    expect(options.ssr).toBeUndefined();
    expect(options.server).toBe('src/main.server.ts');
    expect(toStaticOutput(toStaticOutput(SSR_ANGULAR_JSON))).toBe(toStaticOutput(SSR_ANGULAR_JSON));
  });

  it('drops the script and the packages only the Node server used', () => {
    const manifest = JSON.parse(withoutNodeServer(SSR_PACKAGE_JSON));
    expect(manifest.scripts).toEqual({ start: 'ng serve' });
    expect(manifest.dependencies).toEqual({ '@angular/ssr': '^22.3.0' });
    expect(manifest.devDependencies).toEqual({});
  });

  it('waits for the design of the store, starts with the sample data and lets the store choose the mode', () => {
    const config = adaptStorefrontConfig(APP_CONFIG);
    expect(config).not.toContain('provideThemeInitializer');
    expect(config).toContain('provideStorefront()');
    expect(config).toContain(
      "import { provideStorefront } from '@shared/storefront/storefront.providers';",
    );
    expect(config).toContain('provideSampleData()');
    expect(config).toContain("import { provideSampleData } from './data.providers';");
    expect(config).toContain('{ provide: LUCIDE_ICONS, useValue: {} }');
  });

  it('hides the page before it paints until the application shows the mode the visitor chose or the system one', () => {
    const html = '<html>\n  <head>\n    <title>shop</title>\n  </head>\n  <body></body>\n</html>\n';
    const once = addStoreModeScript(html, 'shop');
    expect(once).toContain(STORE_MODE_MARKER);
    expect(once).toContain('html.store-mode-pending shop-root');
    expect(once).toContain('animation: store-mode-shown 0s 3s forwards;');
    // Following the system, the wanted mode is the browser's when the visitor chose none.
    expect(once).toContain("root.hasAttribute('data-store-system')");
    expect(once).toContain("window.matchMedia('(prefers-color-scheme: dark)')");
    // While it is hidden `theme-switching` keeps colour transitions at 0 s, so nothing fades from one mode to the other.
    expect(once).toContain("root.classList.add('store-mode-pending', 'theme-switching');");
    expect(once).toContain("root.getAttribute('data-store-bg-' + wanted)");
    expect(once.indexOf('<script>')).toBeLessThan(once.indexOf('</head>'));
    expect(addStoreModeScript(once, 'shop')).toBe(once);
    expect(() => addStoreModeScript('<body></body>', 'shop')).toThrow(/<\/head>/);
  });
});
