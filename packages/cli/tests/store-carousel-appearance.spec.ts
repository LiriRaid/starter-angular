import { readFileSync, readdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';

const read = (path: string): string =>
  readFileSync(fileURLToPath(new URL(`../../../blueprints/${path}`, import.meta.url)), 'utf8');

/** Every stylesheet of the store sections: the shared rules are split by concern (tokens, layout, modes). */
const storeCss = (): string => {
  const folder = 'store-sections/src/app/shared/store-sections';
  const dir = fileURLToPath(new URL(`../../../blueprints/${folder}`, import.meta.url));
  return readdirSync(dir)
    .filter((name) => name.endsWith('.css'))
    .map((name) => read(`${folder}/${name}`))
    .join('\n');
};

describe('store carousel appearance', () => {
  it('uses cover for the storefront inline and fullscreen without changing other carousels', () => {
    const store = read(
      'store-sections/src/app/shared/store-sections/store-carousel-section.ts.tpl',
    );
    const css = storeCss();
    const template = read(
      'components/sa-carousel/src/app/shared/components/sa-carousel/sa-carousel.html.tpl',
    );
    const component = read(
      'components/sa-carousel/src/app/shared/components/sa-carousel/sa-carousel.ts.tpl',
    );
    expect(store).toContain('[fullscreenCover]="true"');
    expect(css).toMatch(
      /\.store-carousel sa-carousel \.carousel-img\s*\{[^}]*object-fit:\s*cover/s,
    );
    expect(css).toMatch(
      /\.store-carousel-fullscreen \.fullscreen-img\s*\{[^}]*object-fit:\s*cover/s,
    );
    expect(template).toContain('[class.store-carousel-fullscreen]="fullscreenCover()"');
    expect(component).toContain('readonly fullscreenCover = input<boolean>(false)');
  });

  it('paints the store zoom button with the colors of the store buttons, in both modes', () => {
    const css = storeCss();
    expect(css).toMatch(
      /\.store-page \.store-carousel sa-carousel \.expand-btn\s*\{[^}]*background:\s*var\(--store-button-bg[^;]*;[^}]*color:\s*var\(--store-button-text/s,
    );
    expect(read('store-sections/src/app/shared/store-sections/store-sections.html.tpl')).toContain(
      '[attr.data-store-mode]="look().mode"',
    );
  });
});
