# CLI reference

Use `sa --help` and `sa <command> --help` for current flags. `sa list` describes available and planned choices; planned options are not necessarily selectable.

| Command                             | Purpose                                              |
| ----------------------------------- | ---------------------------------------------------- |
| `sa new <name>`                     | Create a project with the wizard or flags.           |
| `sa init`                           | Record configuration of an existing Angular project. |
| `sa add <capability> [value]`       | Add supported capabilities to a project.             |
| `sa generate feature <name>`        | Generate a feature with routing and navigation.      |
| `sa generate component <name>`      | Generate a component.                                |
| `sa test`, `sa lint`, `sa format`   | Run the project's checks.                            |
| `sa info`, `sa config`, `sa doctor` | Inspect the project and environment.                 |
| `sa list`, `sa version`             | Inspect options and versions.                        |

`--defaults` avoids prompts, explicit flags override defaults, and `--config <file>` reads JSON configuration. Choices are recorded in `starter-angular.config.json`.

`--language es|en` (on `new` and `init`; `language` in `--config`) chooses the language of the whole project, Spanish by default. `sa add` and `sa generate` write in the recorded language, and a project of an earlier version, which records none, counts as Spanish. `--no-install` and `--no-git` skip dependency installation and Git initialization. `--dry-run` is also supported by `init`, `add` and `generate`; inspect plans before changing existing projects. There is no command that migrates a project to a later version.

## Component selection

In the interactive `sa new` wizard, both CSR backoffice kinds offer the same three choices: the recommended 16 components, all 38 components, or none. The next checklist lets you customize a non-empty choice. The UI System is included when the selection is non-empty. Choosing none for an Ecommerce backoffice still generates the native components required by its store appearance editor. `--defaults` keeps the existing kind-specific set (36 for a regular backoffice, all 38 for an ecommerce backoffice); the Starter SSR storefront always includes all components. For direct CLI configuration, use `--components none`, `recommended`, `backoffice` or `all`, or pass ids such as `--components button,modal` for a custom selection.
