import { describe, expect, it } from 'vitest';
import {
  STORE_MODE_SCRIPT,
  adaptStorefrontConfig,
  addStorefrontHead,
  addStoreStyles,
  toStaticOutput,
  withoutInlinedCss,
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
import { provideRouter } from '@angular/router';

export const appConfig: ApplicationConfig = {
  providers: [
    provideRouter([]),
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

  it('keeps the styles out of the HTML, so dark mode does not flash light', () => {
    const config = JSON.parse(SSR_ANGULAR_JSON);
    config.projects.shop.architect.build.configurations = { production: { outputHashing: 'all' } };
    const edited = JSON.parse(withoutInlinedCss(JSON.stringify(config)));
    expect(edited.projects.shop.architect.build.configurations.production.optimization).toEqual({
      styles: { minify: true, inlineCritical: false },
    });
    expect(withoutInlinedCss(SSR_ANGULAR_JSON)).toBe(SSR_ANGULAR_JSON);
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
    // La tienda vuelve arriba al cambiar de página.
    expect(config).toContain("withInMemoryScrolling({ scrollPositionRestoration: 'top' })");
  });

  it('writes the head of the store: Spanish, the site name, its own fonts and the mode script', () => {
    const html =
      '<html lang="en">\n  <head>\n    <title>shop</title>\n    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@100..900&display=swap" rel="stylesheet" />\n  </head>\n  <body></body>\n</html>\n';
    const once = addStorefrontHead(html, 'shop</script>', 'es');
    expect(once).toContain('<html lang="es">');
    expect(once).not.toContain('fonts.googleapis.com');
    expect(once).toContain('"@type":"WebSite"');
    expect(once).not.toContain('shop</script>"');
    expect(once).toContain('<meta name="color-scheme" content="light dark" />');
    expect(once).toContain('href="/assets/fonts/inter-latin-v21.woff2"');
    expect(once.indexOf(`<script src="${STORE_MODE_SCRIPT}">`)).toBeLessThan(
      once.indexOf('</head>'),
    );
    expect(addStorefrontHead(once, 'shop', 'es')).toBe(once);
    expect(() => addStorefrontHead('<html><body></body></html>', 'shop', 'es')).toThrow(/<\/head>/);
  });

  it('brings the colours of the two modes and serves Inter from the store, once', () => {
    const once = addStoreStyles("@import 'tailwindcss';\n", 'es');
    expect(once).toContain("@import './app/shared/store-sections/store-modes.css';");
    expect(once).toContain("@import './styles/store-scrollbar-styles.css';");
    expect(once.match(/@font-face/g)).toHaveLength(2);
    expect(once).toContain("url('/assets/fonts/inter-latin-ext-v21.woff2')");
    expect(addStoreStyles(once, 'es')).toBe(once);
    const crlf = addStoreStyles("@import 'tailwindcss';\r\n", 'es');
    expect(crlf.replaceAll('\r\n', '')).not.toContain('\n');
  });
});
