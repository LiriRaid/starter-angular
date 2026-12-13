# Third-Party Notices

The CLI installs its runtime dependencies from npm and ships the vendored asset listed below.

No code, assets or configuration from private or employer projects is included in this repository.

## Runtime dependencies of the CLI

Installed from npm, not vendored. Each keeps its own license:

- `ts-morph` (MIT), which bundles the TypeScript compiler (Apache-2.0)
- `jsonc-parser` (MIT)
- `commander`, `@inquirer/prompts`, `execa` and `zod` (MIT)

## Vendored assets in generated projects

- `public/assets/flags-sprite.svg`, written with the `sa-input` component: the country flags of
  [flag-icons](https://github.com/lipis/flag-icons) (MIT, Copyright (c) 2013 Panayiotis Lipiridis)
  as one SVG sprite. The sprite embeds the upstream copyright notice and full MIT license so both
  travel with it in the npm package and in the generated application's assets.
