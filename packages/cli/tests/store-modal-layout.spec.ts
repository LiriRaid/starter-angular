import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { expect, it } from 'vitest';

it('gives both image editors a wider desktop column and a single mobile column', () => {
  for (const name of ['section-items-editor', 'store-products-editor']) {
    const path = new URL(
      `../../../blueprints/store-design/src/app/features/store-appearance/store-appearance/${name}.html.tpl`,
      import.meta.url,
    );
    const html = readFileSync(fileURLToPath(path), 'utf8');
    expect(html).toContain('grid-cols-1');
    expect(html).toContain('md:grid-cols-[minmax(0,26rem)_minmax(0,1fr)]');
  }
});
