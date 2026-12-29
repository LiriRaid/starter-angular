# Starter Angular CLI

`sa` creates [Angular](https://angular.dev/) applications with a ready-made architecture (Screaming Architecture, a
navigation tree, an app shell, design preferences and native `sa-` components) and adds those pieces one at a time to
a project that already exists. It runs the official `ng new` and never replaces the Angular CLI. The code it generates
is yours: Starter Angular is not a runtime dependency of the applications it creates.

> **Version 0.2.6 is the last published version.** The CLI is finished: it stays on npm and here, under the MIT license, for the community to use and fork. No later releases are planned.

## Install

Requires Node.js `^22.22.3 || ^24.15.0 || >=26.0.0`.

| Package manager | Install globally                            | Run without installing                          |
| --------------- | ------------------------------------------- | ----------------------------------------------- |
| npm             | `npm install -g @liriraid/starter-angular`  | `npx @liriraid/starter-angular new my-app`      |
| pnpm            | `pnpm add -g @liriraid/starter-angular`     | `pnpm dlx @liriraid/starter-angular new my-app` |
| Yarn            | `yarn global add @liriraid/starter-angular` | `yarn dlx @liriraid/starter-angular new my-app` |

The package installs two binaries with the same behavior: the short `sa` and the full `starter-angular`.

> **`sa` on some Linux systems.** The `acct` / `psacct` package installs `sa`, the process accounting summary tool,
> and it can sit before this CLI in your `PATH`. `starter-angular` works whatever `sa` points to, so use it there (or
> `npx @liriraid/starter-angular`).

## Use

```sh
sa new my-app             # the wizard asks for each option
sa new my-app --defaults  # the recommended set, no prompts
sa new my-app --dry-run   # draws the files it would create as a tree and writes nothing
sa new my-app --language en  # the whole project in English (es by default)
```

| Command                            | What it does                                                                                             |
| ---------------------------------- | -------------------------------------------------------------------------------------------------------- |
| `new`                              | Creates a project (wizard, flags, `--defaults`, `--config`, `--dry-run`)                                 |
| `init`                             | Prepares an Angular project that `sa new` did not make                                                   |
| `add <capability> [value]`         | Adds architecture, routing, app shell, components, UI System, icons, rendering or tooling                |
| `generate` (`g`) `<kind> <name>`   | Generates a `feature` or a `component` that follows the architecture of the project                      |
| `test`, `lint`, `format`           | Run the tests, the lint and the format of the project through its package manager, from any folder of it |
| `list`, `info`, `config`, `doctor` | See what each option is, the options of the project, its configuration and the state of your environment |
| `version`                          | Prints the version of the CLI and of the Angular CLI it runs                                             |

`sa --help` lists every command and `sa <command> --help` shows the flags and examples of each one.

## What it generates, and what it does not

Each command creates an independent Angular application that opens with sample data, so every screen can be tried before there is a backend:

| Application              | Command                                                                     | What it brings                                                                                                                                                                                                                          |
| ------------------------ | --------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Backoffice               | `sa new my-app --defaults`                                                  | Login, home, metrics (PDF and Excel), notifications, users, roles, permissions, orders, customers, products with the sale in the shop, conversations, mail, design preferences with the UI System, and the documentation of the project |
| Backoffice for ecommerce | `sa new my-app --defaults --backoffice-kind ecommerce`                      | The same, plus the appearance editor of the store (sections, palette, live preview) and the image library                                                                                                                               |
| Storefront               | `sa new my-shop --defaults --rendering starter-ssr --ssr-purpose ecommerce` | Home and pages drawn from the design, product, brand, cart, checkout, account, orders, chat, newsletter and SEO, prerendered with incremental hydration                                                                                 |

Each application comes whole in one language, Spanish or English: the first question of `sa new`, or `--language es|en`. A
backoffice is served on `http://localhost:4200` and a storefront on `http://localhost:4201`, so both run at the same time.

**What it does not bring:** a backend, a database, real authentication, payments, delivery, file storage or deployment. The login enters with a sample session, and what you change lives in memory until you reload. Each domain (orders, products, users, chat, mail...) is a port with two versions: the in-memory sample and an HTTP adapter whose comments name the endpoints it expects. Connect them one by one in `src/app/app.config.ts`; the [guide](https://github.com/LiriRaid/starter-angular/blob/main/docs/connect-a-backend.md) shows how, with your own API or with any provider. The applications are separate projects and do not share data until you connect both to your API; permissions must always be checked on your server.

Preview any command with `--dry-run`. See the [ecommerce guide](https://github.com/LiriRaid/starter-angular/blob/main/docs/ecommerce.md) for setup and integration boundaries.

## More

- Full documentation, options and examples: the [repository README](https://github.com/LiriRaid/starter-angular#readme).
- Decisions behind the CLI: [`docs/`](https://github.com/LiriRaid/starter-angular/tree/main/docs).
- What changed in each version: [CHANGELOG](https://github.com/LiriRaid/starter-angular/blob/main/CHANGELOG.md).
- Problems and ideas: [issues](https://github.com/LiriRaid/starter-angular/issues). For security reports see
  [SECURITY.md](https://github.com/LiriRaid/starter-angular/blob/main/SECURITY.md).

## Not affiliated with Google

Starter Angular is an independent, community-driven project. It is not affiliated with, sponsored by, or endorsed by
Google or the Angular team. "Angular" is a trademark of Google, used here only to describe what the tool is for.

## License

[MIT](https://github.com/LiriRaid/starter-angular/blob/main/LICENSE). Third-party notices:
[THIRD_PARTY_NOTICES.md](https://github.com/LiriRaid/starter-angular/blob/main/THIRD_PARTY_NOTICES.md).
