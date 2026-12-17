# Plan 0028: The storefront with incremental hydration

Decision: [ADR-0031](../adr/0031-storefront-with-incremental-hydration.md). It starts after steps 10 and 11 of
[plan 0027](0027-backoffice-for-ecommerce-and-component-defaults.md), so the storefront is born with the theme and the
background of the store, and ends before its step 14. Each step runs only the specs of what it changes.

| #   | Step                                                                                                                                     | Gate                                                              | State |
| --- | ---------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------- | ----- |
| 1   | ADR-0031, this plan and the index in `docs/README.md`                                                                                    | `format:check`                                                    | done  |
| 2   | `shared/store-sections`: one component per type, taken out of `store-preview`, which draws them; nothing changes on screen               | specs of the sections and the preview; the eyes, before and after |       |
| 3   | The sections and the components they use render on the server                                                                            | a server render of every type with no error                       |       |
| 4   | The port of the published design: the sample document, the HTTP implementation, and the hand-over to the browser                         | specs of the port                                                 |       |
| 5   | The home page: the sections in order, what hydrates at once and what on view, unknown types skipped; the page for an unknown address     | specs; the eyes; no hydration warnings                            |       |
| 6   | The theme of the store in the server, and the choice of the visitor in a cookie                                                          | specs; no flash on reload                                         |       |
| 7   | CLI: `--ssr-purpose ecommerce` available in the wizard, the flags, `sa list`, `sa info` and `--dry-run`; README of the generated project | specs of those commands                                           |       |
| 8   | The two applications generated with the real Angular CLI, built and compared: the same document gives the same home                      | build of both; the eyes, light and dark                           |       |
