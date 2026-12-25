import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { expect, it } from 'vitest';

it('keeps the storefront scrollbar and component colors on the store palette', () => {
  // The shared rules of the store are split by concern (tokens, layout, modes): read them all.
  const dir = fileURLToPath(
    new URL('../../../blueprints/store-sections/src/app/shared/store-sections/', import.meta.url),
  );
  const css = readdirSync(dir)
    .filter((name) => name.endsWith('.css'))
    .map((name) => readFileSync(join(dir, name), 'utf8'))
    .join('\n');
  // The page and every place that draws store pieces (sections, page frame, chat, cart) take the store variables.
  const scoped =
    /\.store-section,\s*__PREFIX__-store-page-frame,\s*__PREFIX__-store-chat > \.chat,\s*\.store-cart-drawer-content\s*\{([^}]*)\}/s.exec(
      css,
    )?.[1] ?? '';
  expect(css).toMatch(
    /\.store-page\s*\{[^}]*--app-scrollbar-thumb:\s*var\(--store-scrollbar-thumb\)/s,
  );
  expect(scoped).toMatch(/--app-scrollbar-thumb:\s*var\(--store-scrollbar-thumb\)/);
  expect(scoped).toMatch(/--sa-primary-color:\s*var\(--store-control-accent\)/);
  expect(scoped).toMatch(/--app-panel-bg:\s*var\(--store-card\)/);
  expect(scoped).toMatch(/--app-border-color:\s*var\(--store-border\)/);
  expect(scoped).toMatch(/--app-text-color:\s*var\(--store-text\)/);
});
