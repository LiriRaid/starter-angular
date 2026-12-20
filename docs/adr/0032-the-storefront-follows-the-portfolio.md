# ADR-0032: The storefront follows the portfolio, and is connected in the generated project

- Status: accepted
- Date: 2026-12-17
- Deciders: project maintainer
- Refines: [ADR-0031](0031-storefront-with-incremental-hydration.md), decisions 3, 5 and 6

## Context

ADR-0031 brought the storefront into 0.2.0. Before building it, the maintainer set its limits: the CLI creates the two
applications with their structure, components, routing and server rendering, and the storefront takes the configuration
of the server rendering of the maintainer's portfolio (`portfolio-liriraid`). The rest is done in the two projects once
they exist: the database and API (Supabase first), the live preview from the backoffice, the Worker, the cache and the
domains on Cloudflare. The portfolio prerenders every route (`outputMode: "static"`, `RenderMode.Prerender` on `**`, no
Node server) and hydrates its sections with `@defer (hydrate on viewport; prefetch when hasInteracted())`.

## Decision

1. **The server rendering of the portfolio.** `--ssr-purpose ecommerce` keeps `main.server.ts`, `provideServerRendering
(withRoutes(...))`, `RenderMode.Prerender` on every route and the hydration providers of the Starter SSR, sets
   `outputMode: "static"`, and drops the Node server of `ng add @angular/ssr` (`src/server.ts`, its script and
   `express`). Each section other than the header is a `@defer (on immediate; hydrate on viewport; hydrate when ...;
prefetch when interacted())`: the first one after the header hydrates at once, the rest as they come into view, and
   their code is fetched after the first interaction, as in the portfolio. Drawn in the browser (the preview of the
   backoffice), each one loads at once.
2. **A fallback design, not a connection.** The home draws `SAMPLE_STORE_DOCUMENT` through the `STORE_DOCUMENT_SOURCE`
   port; the server hands the document to the browser with `TransferState`. The HTTP implementation of ADR-0031,
   decision 3, is not shipped: the source of the published design is written in the generated project.
3. **The mode without a flash, as the portfolio's theme.** The server marks `<html>` with the mode of the store and the
   background of each mode; a script in `index.html` paints the background of the mode the visitor chose and, when it is
   not the one of the page, hides the page until the application paints it (after 3 s it shows itself anyway). It
   replaces the cookie of ADR-0031, decision 5, which a prerendered page cannot read. The sample design brings the switch
   between light and dark in its header, and an own link (`/path`) changes page with the router, without a reload.
4. **Routes as in the portfolio.** The home is `/` and an unknown address goes back to it, instead of a page of its own
   (ADR-0031, decision 6).
5. **The mobile look by width.** Each section is a CSS container: it takes its mobile look from its own width, in the
   store and in the preview of the backoffice alike.

## Alternatives considered

- **Server rendering on each request with an edge cache (as VARCA):** it is what the deployment needs to show a saved
  change in a minute, but it belongs to the Worker, which is set up in the generated project.
- **The live preview (POST or `postMessage` to the store in an iframe) in the CLI:** postponed with the connections; the
  backoffice keeps its own preview, drawn with the same pieces.

## Consequences

- Positive: the two applications are generated ready to try, with one drawing of each section and the configuration of
  a site already in production.
- Negative: a published change needs a new build until the generated project moves the home to server rendering in the
  Worker, a step of the generated project.
- Out of the CLI: Supabase, the API, the live preview, the Worker, the cache and the domains.
