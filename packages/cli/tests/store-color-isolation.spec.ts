import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { expect, it } from 'vitest';

it('keeps the storefront scrollbar and component colors on the store palette', () => {
  const css = readFileSync(
    fileURLToPath(
      new URL(
        '../../../blueprints/store-sections/src/app/shared/store-sections/store-sections.css',
        import.meta.url,
      ),
    ),
    'utf8',
  );
  expect(css).toMatch(
    /\.store-page\s*\{[^}]*--app-scrollbar-thumb:\s*var\(--store-control-accent\)/s,
  );
  expect(css).toMatch(
    /\.store-section\s*\{[^}]*--app-scrollbar-thumb:\s*var\(--store-control-accent\)/s,
  );
  expect(css).toMatch(/\.store-section\s*\{[^}]*--app-border-color:\s*var\(--store-border\)/s);
  expect(css).toMatch(/\.store-section\s*\{[^}]*--app-text-color:\s*var\(--store-text\)/s);
  expect(css).toMatch(
    /\.store-page\[data-store-mode='dark'\][^{]*\.expand-btn\s*\{[^}]*background:\s*var\(--store-card\)/s,
  );
});
