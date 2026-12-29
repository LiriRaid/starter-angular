# Starter Angular

> **Version 0.2.6 is the last published version.** The CLI is finished: it stays on npm and here, under the MIT license, for the community to use and fork. No later releases are planned.

Starter Angular creates Angular applications that are already built: a Screaming Architecture, a navigation tree, a design base with native `sa-` components, and a complete backoffice or storefront without any business in them. It builds a project at once with `sa new` or piece by piece with `sa add`, and adopts an Angular project it did not make with `sa init`.

Starter Angular is an independent, community-driven ecosystem of developer tools for [Angular](https://angular.dev/). Its goal is to remove the repetitive work every Angular team redoes when starting an application: architecture, routing, app shell, layouts, theming and reusable UI.

Starter Angular is an independent project by [LiriRaid](https://github.com/LiriRaid). It is not affiliated with, sponsored by, or endorsed by Google or the Angular team: "Angular" is a trademark of Google, used here only to describe what the tools are for.

The generated code belongs entirely to the developer. Starter Angular is not a runtime dependency of the applications it creates, and the official Angular CLI keeps working as usual.

**Starter Angular and Starter for Angular.** The project, the CLI, the package and the repository are called **Starter Angular** (`sa`). The website uses **Starter for Angular** because that is what it is: a starter for Angular applications that is already built, with its architecture, structure, conventions, styles and native components, so a team only writes its business. The developer can change the styles, the colors and the properties of any component, but never has to build a button from scratch. It follows the conventions of Angular and the ones the community uses, and it never presents itself as Angular or as an official tool.

## What 0.2.6 generates, and what it does not

Each command creates an independent Angular application that opens with sample data, so every screen can be tried before there is a backend:

| Application              | Command                                                                     | What it brings                                                                                                                                                                                                                          |
| ------------------------ | --------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Backoffice               | `sa new my-app --defaults`                                                  | Login, home, metrics (PDF and Excel), notifications, users, roles, permissions, orders, customers, products with the sale in the shop, conversations, mail, design preferences with the UI System, and the documentation of the project |
| Backoffice for ecommerce | `sa new my-app --defaults --backoffice-kind ecommerce`                      | The same, plus the appearance editor of the store (sections, palette, live preview) and the image library                                                                                                                               |
| Storefront               | `sa new my-shop --defaults --rendering starter-ssr --ssr-purpose ecommerce` | Home and pages drawn from the design, product, brand, cart, checkout, account, orders, chat, newsletter and SEO, prerendered with incremental hydration                                                                                 |

Each application comes whole in one language, **Spanish** or **English**: the first question of `sa new`, or `--language es|en`. It covers the screens, notices and errors, accessible names, SEO and the `lang` of the document, date formats, sample data, the comments and tests of the code, the guides in `docs/`, the READMEs and `/docs` with its project bulletin. Routes and storage keys are in English in both ([ADR-0037](docs/adr/0037-project-language.md)).

A backoffice is served on `http://localhost:4200` and a storefront on `http://localhost:4201`, so both run at the same time. The port is `serve.options.port` in the `angular.json` of each project.

**What it does not bring:** a backend, a database, real authentication, payments, delivery, file storage or deployment. The login enters with a sample session, and what you change lives in memory until you reload. Each domain (orders, products, users, chat, mail...) is a port with two versions: the in-memory sample and an HTTP adapter whose comments name the endpoints it expects. Connect them one by one in `src/app/app.config.ts`; the [guide](docs/connect-a-backend.md) shows how, with your own API or with any provider. The applications are separate projects and do not share data until you connect both to your API; permissions must always be checked on your server.

See the [ecommerce guide](docs/ecommerce.md), [CLI reference](docs/cli-reference.md) and [documentation index](docs/README.md). For exact commands and current options use `sa --help`, `sa new --help` and `sa list`.

## The options of `sa new`

`sa new Demo` asks for each option with its official documentation and a description, or takes the **default set** with `--defaults`. Only what has one best answer is marked _Recommended_ (and preselected); the shape of the project is your call. The questions are chained ([ADR-0010](docs/adr/0010-routed-wizard-layout-modes-and-design-preferences.md)): the architecture comes first and each answer decides what follows. With the **Angular default structure** the wizard only asks the stylesheet and the rendering (Client-Side Rendering or Default Angular SSR); with the **Screaming Architecture** everything opens, in this order:

| Option          | Default of `--defaults`                                                                                 | Other choices                                                                                                                     |
| --------------- | ------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| Language        | Spanish                                                                                                 | English (`--language en`). Asked first, with every architecture                                                                   |
| Architecture    | Screaming Architecture                                                                                  | Angular default structure                                                                                                         |
| Routing         | Starter Angular Routing                                                                                 | Default Angular Routing                                                                                                           |
| Stylesheet      | **Tailwind CSS** (recommended)                                                                          | CSS, SCSS, Sass (indented), Less                                                                                                  |
| Rendering       | **Client-Side Rendering** (recommended)                                                                 | Default Angular SSR; Starter Angular SSR + Incremental Hydration (Screaming only)                                                 |
| Starter SSR for | Ecommerce (with Starter SSR)                                                                            | Landing page (not available)                                                                                                      |
| App shell       | Starter Angular App Shell                                                                               | None (the default Angular look)                                                                                                   |
| Layout          | **Floating (wide)** (recommended)                                                                       | Compact sidebar (joined)                                                                                                          |
| Presence        | Comes with the app shell                                                                                | None, without the app shell                                                                                                       |
| Components      | Every component but the two of a store (36) for a backoffice, all (38) for ecommerce and the storefront | Recommended (16), all (38), none, or `--components button,modal` for a custom set. The shell always brings the ones it draws with |
| UI System       | Included for a backoffice with a non-empty component selection                                          | Starter Angular UI System: the catalog of the components you have, in the design preferences (needs the shell and components)     |
| Icons           | **Lucide Icons** (recommended)                                                                          | None                                                                                                                              |

**Press Esc to go back.** Every question of the wizard (lists, the components checklist, yes/no) goes back to the one before it with its answer selected, and what depends on the change is asked again; the first question has nothing before it. The last question lists _Create the project_, _Change an answer_ (pick which one from the answers so far) and _Cancel_ ([ADR-0013](docs/adr/0013-wizard-can-go-back.md)). Values given with flags or `--config` are never asked, so never revisited.

What you get underneath: the **Screaming Architecture** ([ADR-0002](docs/adr/0002-screaming-architecture-profile.md)); a navigation tree with page titles and breadcrumbs ([ADR-0003](docs/adr/0003-starter-routing.md)); and, with the components, the design base ([ADR-0007](docs/adr/0007-structure-design-and-components.md)): `src/styles.css` importing the `src/styles/**/*-styles.css` files (theme tokens, typography, scrollbars, one stylesheet per component) and `shared/animations`, `core/theme` (`ThemeService`, palettes), `core/common/icons` (Lucide registration), the generic utilities of `shared`, and the **`sa-` components** (button, input, select, modal, drawer, toast, tabs, table, datepicker, ...) ported whole, each with its spec. The design and the components are Tailwind CSS code, so they need Tailwind CSS, the Screaming Architecture and Lucide Icons; the wizard enforces it ([ADR-0004](docs/adr/0004-explicit-wizard-and-recommended-defaults.md)). With the **App Shell** ([ADR-0008](docs/adr/0008-app-shell.md)), a new project opens as a finished backoffice ([ADR-0035](docs/adr/0035-complete-backoffice-and-storefront.md)): the sidebar, the header with search and notifications, the breadcrumb, and the screens listed above. It brings the `sa-` components it draws with. The user menu's **Design preferences** (_Preferencias de Diseño_ in Spanish) opens `/preference-design` ([ADR-0010](docs/adr/0010-routed-wizard-layout-modes-and-design-preferences.md)), a page with the tabs Apariencia, Tema, UI and Otros whose changes (layout cards, colours, light or dark, radius, button size, density, font size, breadcrumb, animations) apply in real time and are kept with _Guardar cambios_; with the **UI System** its UI tab also lists the installed components (the ones the project has, not a fixed list) with a live preview, its code and the tokens that change it. The layout is a design preference of the whole platform ([ADR-0029](docs/README.md#decisions)): the cards switch the shell at once, with signals and no reload, and _Guardar cambios_ keeps the design through a `DESIGN_PREFERENCES_STORE` that the developer connects to the API (in memory by default, so without a backend it lasts until the page is reloaded; an `HttpDesignPreferencesStore` ships and `docs/design-preferences.md` documents the endpoint). The users who are online get an alert and see the new design when they reload; nothing is kept in `localStorage`. `home` welcomes with the name of the project, the navigation and what to connect next, and `/docs` carries the documentation of the project and its bulletin inside the application ([ADR-0036](docs/adr/0036-inbox-pieces-buttons-and-project-bulletin.md)). **Presence** ([ADR-0009](docs/adr/0009-presence-documentation-and-welcome-home.md)) comes with the shell: the status of the user menu (online, away, busy, invisible, with a duration) over a transport you connect, with a guide in `docs/presence.md`. Every piece a project brings has a README next to it, and the README of the project itself says what it has and how to run it. The root component is composed in `app.ts` (`<router-outlet />`). The guard and the session port are there; the real authentication is yours to connect.

## Install the CLI

The CLI is available from npm. Any package manager works:

| Package manager | Install globally                            | Run without installing                          |
| --------------- | ------------------------------------------- | ----------------------------------------------- |
| npm             | `npm install -g @liriraid/starter-angular`  | `npx @liriraid/starter-angular new my-app`      |
| pnpm            | `pnpm add -g @liriraid/starter-angular`     | `pnpm dlx @liriraid/starter-angular new my-app` |
| Yarn            | `yarn global add @liriraid/starter-angular` | `yarn dlx @liriraid/starter-angular new my-app` |

Yarn 2 and later have no global installs; use `yarn dlx`. Then run `sa new my-app` (or `starter-angular new my-app`). To work on the CLI itself, install it from a clone (see below). The package manager of the
generated project is chosen separately, with `--package-manager` or in the wizard.

## Try the CLI (development)

Requires Node.js `^22.22.3 || ^24.15.0 || >=26.0.0` (the range of the Angular CLI it runs) and pnpm.

```sh
pnpm install
pnpm build
node packages/cli/dist/bin.js new my-app            # interactive wizard
node packages/cli/dist/bin.js new my-app --defaults # default set, no prompts
node packages/cli/dist/bin.js new my-app --dry-run  # show the files it would create as a tree, create nothing
                                                    # (sa add, sa generate and sa init take --dry-run too)
node packages/cli/dist/bin.js new my-app --style scss --rendering ssr
node packages/cli/dist/bin.js new my-app --defaults --architecture angular-default --routing angular --components none
```

`sa new` runs the official `ng new` (Angular CLI 22.3.0, the tested version) with every option set
explicitly, then installs dependencies and creates the initial Git commit. Interactive and
non-interactive runs (`--defaults`, flags, `--config <file>`) produce the same validated
configuration, which is saved in `starter-angular.config.json` inside the new project.

`sa --help` lists the commands and the options, like `ng --help`; `sa <command> --help` shows the flags and examples of each one:

| Command                            | What it does                                                                                                                      |
| ---------------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| `new`                              | Create a project (wizard, flags, `--defaults`, `--config`, `--dry-run`)                                                           |
| `init`                             | Set up an Angular project that `sa new` did not make: it reads what the project has and writes `starter-angular.config.json`      |
| `add <capability> [value]`         | Add `architecture`, `routing`, `app-shell`, `presence`, `components`, `ui-system`, `icons`, `rendering` or `tooling` to a project |
| `generate` (`g`) `<kind> <name>`   | Create a `feature` (folder, lazy route, navigation entry) or a `component`                                                        |
| `test [args...]`                   | Run the tests of any Angular project: `ng test` through its package manager, with your arguments and its exit code                |
| `lint [--fix]`, `format [--check]` | Run the `lint` and `format` scripts of the project (`lint:fix`, `format:check` with the flag), with the exit code of the script   |
| `list`, `info`, `config`, `doctor` | See what each option is, the project's options, change them in the configuration and check the environment                        |
| `version`                          | Print the version of the CLI and of the Angular CLI it runs                                                                       |

`sa version` (or `-v`) prints the version of the CLI and the one of the Angular CLI that `sa new` runs (the tested one, not the latest on npm). `sa list` prints one table: the id of each option, the commands that add it and ask for it (`sa add ...`, `sa new --...`, none while it is planned) and its name, description and documentation.

## Build a project piece by piece

`sa new` builds a project at once; `sa add` builds it one piece at a time and ends in the same place. Each `sa add` looks at what the project has, adds only what is missing, never overwrites what you wrote and says what it did ([ADR-0019](docs/adr/0019-commands-for-existing-projects.md), [ADR-0022](docs/adr/0022-adding-an-architecture-to-an-existing-project.md), [ADR-0023](docs/adr/0023-sa-add-completes-what-a-capability-needs.md)):

- **It lists the choices.** In a terminal `sa add architecture` shows the architectures (the planned ones listed, not selectable), `sa add rendering` the two server renderings, and `sa add components` a checklist of the 38 components: the ones the project has come ticked and blocked (`(already in the project)`), the recommended ones are marked `(recommended)`.
- **It completes what a capability needs.** The shell needs the routing and the routing needs the Screaming Architecture: `sa add app-shell` on a default Angular project says what is missing, asks once and adds it in order. Outside a terminal it stops and names the commands. `sa add architecture` only adds the structure (the folders, the aliases and the READMEs, without moving anything of yours) and, in a terminal, asks whether to add the routing and the shell too.
- **The components are always your choice.** The UI System, the catalog of the components in the UI tab of the design preferences, needs the shell and components: it never picks them for you, and without them it stops and names `sa add components`. Its catalog is built from the components the project has, so with three components it shows three. When more arrive, `sa add components` offers to complete the catalog (a question in a terminal, a `Next:` line outside one) and `sa add ui-system` does it, without rewriting a catalog you edited ([ADR-0024](docs/adr/0024-ui-system-by-installed-components-budgets-and-project-readme.md)).
- **Lint and format come with every project.** `sa new` adds ESLint with Angular's rules (`eslint.config.mjs`, the packages at the versions the CLI was tested with) and the scripts `lint`, `lint:fix`, `format` and `format:check`, and formats the generated code once after installing so `format:check` starts green; Prettier, Vitest (`ng test`) and zoneless change detection already come from `ng new`. `sa add tooling` gives the same to a project that lacks it and never replaces an ESLint setup you have. `sa test`, `sa lint` (`--fix` runs `lint:fix`) and `sa format` (`--check` runs `format:check`) run the tests, the lint and the format of the project from any folder of it, with the arguments you type, and every project has the `test:watch` script ([ADR-0027](docs/adr/0027-default-eslint-prettier-and-sa-test.md), [ADR-0028](docs/adr/0028-sa-lint-sa-format-and-test-watch.md)).
- **The README follows the project.** `sa new` and each `sa add` replace the README that `ng new` writes with one that says what the project has and its commands, inside a block between `<!-- sa:project -->` and `<!-- /sa:project -->`. Only that block is rewritten; a README you wrote is never touched.
- **The build fits its budgets.** The complete applications get an initial bundle budget of 1.3 MB (warning) and 2 MB (error) and 7 kB for each component stylesheet; a project with only the components, 1 MB and 2 MB, and Angular's 4 kB. A budget you changed is left alone.

Only `sa new` decides the architecture, the stylesheet format, Tailwind CSS, the package manager and
the selector prefix. Only options that can really be generated are offered; `sa list` shows what each
one is, its official documentation and what is planned ([ADR-0006](docs/adr/0006-project-commands.md)). The package installs two binaries with the same behavior: the short `sa` and the full name
`starter-angular`.

> **`sa` on some Linux systems.** The `acct` / `psacct` package installs `sa`, the process accounting
> summary tool, and it can sit before the CLI in your `PATH`. `starter-angular` works whatever `sa`
> points to, so use it there (or `npx @liriraid/starter-angular`).

To install your clone as a global command (no publishing involved), after `pnpm build`:
`pnpm add -g ./packages/cli`, or `npm pack` inside `packages/cli` and `npm install -g` the `.tgz`.

Tests: `pnpm test`. End-to-end tests that run the real Angular CLI (network required) are opt-in:
`SA_E2E=1 pnpm --filter @liriraid/starter-angular exec vitest run tests/e2e.spec.ts` (PowerShell:
`$env:SA_E2E=1`).

## What this project is not

- Not a component library such as PrimeNG, Angular Material or NG-ZORRO.
- Not a backend or a hosted service: it generates the frontend and the contracts to connect yours.
- Not a fork or replacement of Angular CLI or Tailwind CSS.
- **Not affiliated with, sponsored by, or endorsed by Google or the Angular team.** "Angular" is used only to describe compatibility.

## License

[MIT](LICENSE). Third-party software notices live in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
