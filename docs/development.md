# Development and release preparation

Use a supported Node.js version and pnpm 12.9.1. From the repository root:

```sh
pnpm install --frozen-lockfile
pnpm run typecheck
pnpm run lint
pnpm run format:check
pnpm run test
pnpm run build
node packages/cli/dist/bin.js --help
```

The CLI build compiles TypeScript and synchronizes blueprints into the package. Do not run it concurrently with tests reading those generated blueprint files.

## Package checklist

Update `packages/cli/package.json`, the changelog and documentation; run the checks and review `npm pack --dry-run` from `packages/cli`. The `prepack` script rebuilds the CLI and copies its blueprints. Inspect the package and test representative generated projects before release. Published npm package versions cannot be reused.

Publishing and deprecating a previous release are separate registry operations. Verify account and package access and merge the intended changes first. Consult the [npm publishing documentation](https://docs.npmjs.com/cli/commands/npm-publish/) and [deprecation documentation](https://docs.npmjs.com/deprecating-and-undeprecating-packages-or-package-versions/). Never commit registry credentials.
