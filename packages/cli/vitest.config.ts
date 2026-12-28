import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: {
    environment: 'node',
    globalSetup: ['./scripts/vitest-global-setup.mjs'],
    include: ['src/**/*.spec.ts', 'tests/**/*.spec.ts'],
    // A backoffice project copies hundreds of files (ADR-0035): on a loaded machine one generation takes over 15 s.
    testTimeout: 30_000,
    hookTimeout: 30_000,
  },
});
