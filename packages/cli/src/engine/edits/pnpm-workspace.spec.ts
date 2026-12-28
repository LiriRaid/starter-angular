import { describe, expect, it } from 'vitest';
import { addIgnoredBuilds } from './pnpm-workspace.js';

const WORKSPACE =
  "packages:\n  - '.'\n\nallowBuilds:\n  '@parcel/watcher': false\n  esbuild: false\n";

describe('addIgnoredBuilds', () => {
  it('adds the packages to the end of allowBuilds, once', () => {
    const once = addIgnoredBuilds(WORKSPACE, ['core-js']);
    expect(once).toBe(
      "packages:\n  - '.'\n\nallowBuilds:\n  '@parcel/watcher': false\n  esbuild: false\n  core-js: false\n",
    );
    expect(addIgnoredBuilds(once, ['core-js'])).toBe(once);
  });

  it('writes the block when the file has none', () => {
    expect(addIgnoredBuilds("packages:\n  - '.'\n", ['core-js'])).toBe(
      "packages:\n  - '.'\n\nallowBuilds:\n  core-js: false\n",
    );
  });

  it('keeps the value of a package the project already decided', () => {
    const allowed = `${WORKSPACE}  core-js: true\n`;
    expect(addIgnoredBuilds(allowed, ['core-js'])).toBe(allowed);
  });
});
