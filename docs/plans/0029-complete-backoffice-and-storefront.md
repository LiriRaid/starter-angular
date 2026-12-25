# Plan 0029: The complete backoffice and storefront (0.2.4)

Decisions: [ADR-0035](../adr/0035-complete-backoffice-and-storefront.md) and
[ADR-0036](../adr/0036-inbox-pieces-buttons-and-project-bulletin.md).

Rules for every step: selectors and own classes use `__PREFIX__`; no brand, country, provider or backend is generated;
each step runs the specs of what it changes.

| #   | Step                                                                                                                                                                              | Gate                                         | State |
| --- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------- | ----- |
| 1   | ADR-0035 and this plan                                                                                                                                                            | `format:check`                               | done  |
| 2   | Components: visual fixes of the 30 `sa-*` and the new ones in the catalogue and the manifest                                                                                      | component specs; CLI `components` specs      | done  |
| 3   | Design base: theme, component defaults, design preferences, styles, utils, data, animations                                                                                       | specs of `design`; `typecheck`               | done  |
| 4   | Shell and navigation in Spanish: header with notifications and search, sidebar, rail, user menu, breadcrumb; the single HTTP client and the session port                          | specs of `app-shell`, `routing`              | done  |
| 5   | Backoffice modules with ports, stateful sample data and HTTP adapters: metrics, notifications, users, roles, permissions, orders, customers, products, conversations, mail, login | module specs                                 | done  |
| 6   | Backoffice for ecommerce: appearance, image library, media library, store design and sections                                                                                     | specs of `store-design`, `store-sections`    | done  |
| 7   | Storefront: product, brand, cart, checkout, account, chat, SEO, with ports                                                                                                        | specs of `storefront`                        | done  |
| 8   | Engine and wizard: navigation of each kind, the picker of 38 components, removal of the earlier sample pages, README of the project                                               | CLI specs                                    | done  |
| 9   | Inbox pieces, `sa-button` on native buttons, project bulletin, security of the chat and the mails (ADR-0036)                                                                      | specs of what changes                        | done  |
| 10  | Performance: a lighter login scene and store sections that wait below the fold                                                                                                    | specs; Lighthouse on a local build           | done  |
| 11  | The three applications from the packed CLI: install, build, tests, the browser on desktop and mobile, `sa add`                                                                    | build and `ng test` of each application      | done  |
| 12  | Release 0.2.4: version, CHANGELOG, READMEs                                                                                                                                        | full CLI suite; `typecheck`; `lint`; `build` | done  |

## Notes

- The new `blueprints/backoffice` holds `core/http/api-request` (the single client), `core/session` (the `SessionSource`
  port, its in-memory and HTTP versions, `authGuard`), `core/common/business.ts` (name, logo, site, time zone), the
  domains, the screens and `data.providers.ts` with `provideSampleData()` and `provideHttpData()`.
- The login opens on a sample session with a button to go straight to the project; the structure to connect a real
  provider is there, the provider is not.
- Presence lives in the app-shell blueprint and comes with the shell.
- Lighthouse on a local production build of the login, median of several runs: desktop from 91 to 100, mobile from 90 to 97.
