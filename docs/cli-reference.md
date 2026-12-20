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

`--defaults` avoids prompts, explicit flags override defaults, and `--config <file>` reads JSON configuration. Choices are recorded in `starter-angular.config.json`. `--no-install` and `--no-git` skip dependency installation and Git initialization. `--dry-run` is also supported by `init`, `add` and `generate`; inspect plans before changing existing projects. `sa update` is planned, not an automatic migration mechanism.
