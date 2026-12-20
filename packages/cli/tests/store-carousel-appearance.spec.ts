import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';

const read = (path: string): string =>
  readFileSync(fileURLToPath(new URL(`../../../blueprints/${path}`, import.meta.url)), 'utf8');

describe('store carousel appearance', () => {
  it('uses cover for the storefront inline and fullscreen without changing other carousels', () => {
    const store = read(
      'store-sections/src/app/shared/store-sections/store-carousel-section.ts.tpl',
    );
    const css = read('store-sections/src/app/shared/store-sections/store-sections.css');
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

  it('keeps the store zoom button dark with a white icon in dark mode', () => {
    const css = read('store-sections/src/app/shared/store-sections/store-sections.css');
    expect(css).toMatch(
      /\.store-page\[data-store-mode='dark'\] \.store-carousel sa-carousel \.expand-btn\s*\{[^}]*background:[^;]+;[^}]*color:\s*#fff(?:fff)?\s*;/s,
    );
    expect(read('store-sections/src/app/shared/store-sections/store-sections.html.tpl')).toContain(
      '[attr.data-store-mode]="look().mode"',
    );
  });
});
