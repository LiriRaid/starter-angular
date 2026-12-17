# Plan 0027: Backoffice for Ecommerce and a default per component

Decision: [ADR-0030](../adr/0030-backoffice-for-ecommerce-and-component-defaults.md). One step per commit on
`feat/backoffice-ecommerce-and-ui-defaults`; every step starts with its specs, shown red, and ends green on `typecheck`,
`lint`, `format:check` and the related `test`. The full suite, the build and the real e2e (`SA_E2E=1`) run at step 14.

| #   | Step                                                                                                                                                                          | Gate                                    | State                       |
| --- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------- | --------------------------- |
| 1   | ADR-0030, this plan and the index in `docs/README.md`                                                                                                                         | `format:check`                          | done                        |
| 2   | Defaults foundation: `SA_COMPONENT_DEFAULTS`, its service, sanitize and the document field in the design preferences store (memory and HTTP)                                  | specs of service and store              | done                        |
| 3   | First components read their default: button (size, severity, mode), input, select, popover; no visual change when nothing is set                                              | specs of each component                 | done                        |
| 4   | UI System: the default of each card at the top (variant, mode, properties), applied live and saved with _Guardar cambios_                                                     | specs of the catalog and tab; the eyes  | done                        |
| 5   | The rest of the components read their default, in groups (fields, overlays, navigation, feedback)                                                                             | specs per group                         | done                        |
| 6   | CLI: `backofficeKind` in the schema, capabilities, resolve and the wizard; the ecommerce kind skips the components question and brings all; `sa list`, `sa info`, `--dry-run` | specs of wizard, resolve, list, dry-run | done                        |
| 7   | Preferences page by kind: _Apariencia_ for the default; _Apariencia para Backoffice_ and _Apariencia para Ecommerce_ (empty shell) for the ecommerce kind                     | specs of the page; generated project    | done                        |
| 8   | Store design contract: types, sanitize, the registry of section types with their properties and the unknown-type rule                                                         | specs of contract and registry          | done                        |
| 9   | Group _Secciones_: cards with a drag handle (the OmniInbox ticket-card mechanism, over `sa-reorder-list`), a chevron with the properties, the image field and its port        | specs; the eyes, light and dark         | done                        |
| 10  | Group _Tema de la tienda_: palette by role, default mode and visitor switch, disable built-in colours, add a custom ramp                                                      | specs; the eyes, light and dark         |                             |
| 11  | Group _Fondo_ and the preview of the store page with the draft, inside the backoffice                                                                                         | specs; the eyes                         | preview done; Fondo pending |
| 12  | Guide `docs/store-design.md`: the document, GET and PUT with `ETag`, the change notice for the Worker, the version and the unknown-type rule                                  | `format:check`                          |                             |
| 13  | READMEs of the generated project and of the preferences, `CHANGELOG`, `code-review` and `simplify`                                                                            | review clean                            |                             |
| 14  | Try-out: generate the default and the ecommerce backoffice with the real Angular CLI, compare them, fix what shows                                                            | `SA_E2E=1`; full `test`; `build`        |                             |
| 15  | Local release: version 0.2.0, `pnpm add -g ./packages/cli`, both projects again with the installed binary. Publishing to npm waits for the maintainer                         | the installed `sa version`              |                             |

Steps 2 to 5 come first: they improve every backoffice, the default one included, and do not depend on the ecommerce kind.

## Assumptions to confirm while building

- The question _Backoffice_ or _Backoffice for Ecommerce_ comes after the rendering, only for client-side rendering with
  the shell; its place is fixed at step 6 with a `Camino`.
- The ecommerce kind also needs the UI System for the defaults of step 4; whether it is brought as well or stays a
  choice is settled at step 6.
- The image field talks to a `MEDIA_UPLOADER` port with no implementation: the maintainer connects Supabase Storage or R2.
- A section type is added with a version number in the document, never by changing the meaning of an existing type.

## Out of scope

The server-rendered storefront and what it needs (the server-render fixes of the components, the cookie for light and
dark with an early script, the prefetch after the first interaction, `Prerender` or `Server` per route, the cart and
checkout), the Cloudflare Worker, the API, the database, payments, a product source, and a history or undo of published
designs. They come after 0.2.0, once both backoffices are generated and compared.
