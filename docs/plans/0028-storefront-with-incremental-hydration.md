# Plan 0028: The storefront with incremental hydration

Decision: [ADR-0031](../adr/0031-storefront-with-incremental-hydration.md), refined by
[ADR-0032](../adr/0032-the-storefront-follows-the-portfolio.md). It starts after steps 10 and 11 of
[plan 0027](0027-backoffice-for-ecommerce-and-component-defaults.md), so the storefront is born with the theme and the
background of the store, and ends before its step 14. Each step runs only the specs of what it changes.

| #   | Step                                                                                                                                                     | Gate                                                              | State |
| --- | -------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------- | ----- |
| 1   | ADR-0031, this plan and the index in `docs/README.md`                                                                                                    | `format:check`                                                    | done  |
| 2   | `blueprints/store-sections`: the contract and one component per type in `shared/store-sections`, taken out of `store-preview`, which draws them          | specs of the sections and the preview; the eyes, before and after | done  |
| 3   | The sections and the components they use render on the server                                                                                            | a server render of every type with no error                       | done  |
| 4   | The port of the published design: the sample document and the hand-over to the browser (the HTTP source goes in the generated project, ADR-0032)         | specs of the port                                                 | done  |
| 5   | The home page: the sections in order, what hydrates at once and what on view, unknown types skipped; an unknown address goes back to the home (ADR-0032) | specs; the eyes; no hydration warnings                            | done  |
| 6   | The mode of the store in the server, and the choice of the visitor kept with a script in `index.html` (ADR-0032)                                         | specs; no flash on reload                                         | done  |
| 7   | CLI: `--ssr-purpose ecommerce` available in the wizard, the flags, `sa list`, `sa info` and `--dry-run`; README of the generated project                 | specs of those commands                                           | done  |
| 8   | The two applications generated with the real Angular CLI, built and compared: the same document gives the same home                                      | build of both; the eyes, light and dark                           | done  |

## Notes

- Step 3: the prerender of the sample home draws its eight sections in the server HTML; the build has no warnings.
- Step 5: in a page nobody touched, only the code of the first section after the header is fetched; the rest stays as
  the HTML of the server until it comes into view or the visitor interacts, as in the portfolio.
- Step 6: with the switch on, a visitor who chose the other mode gets the page hidden on its first paint and shown in
  that mode once the application paints it.
- After 0.2.0, in the generated projects: the source of the published design (Supabase), the live preview from the
  backoffice, the home rendered on each request in the Worker with its cache, and the domains.
