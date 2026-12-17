# ADR-0031: The storefront, rendered on the server from the published design

- Status: accepted
- Date: 2026-12-17
- Deciders: project maintainer
- Refines: [ADR-0030](0030-backoffice-for-ecommerce-and-component-defaults.md): its decision 6 left the server-rendered
  storefront out of 0.2.0; the maintainer brings its home page in

## Context

The backoffice for an ecommerce edits the sections of the home of the store, but nothing draws them outside of its own
preview: `store-preview` holds the markup and the styles of every type, with sample products and links that go nowhere.
`--ssr-purpose ecommerce` is listed as under construction. The maintainer wants the CLI to generate the two applications
of a store before 0.2.0 is published, so that they can be connected and deployed afterwards.

## Decision

1. **`sa new --rendering starter-ssr --ssr-purpose ecommerce`** generates the storefront: server rendering with
   incremental hydration, no application shell, and every component.
2. **The sections are shared pieces, not components of the UI System.** Each type is a component in
   `shared/store-sections`, with its styles. The CLI copies the same files to the backoffice for an ecommerce and to the
   storefront, and the preview of the backoffice draws them, so what is previewed is what the store shows.
3. **The design comes through a port.** The storefront reads the published document in the server and hands it to the
   browser with the page. It starts with a sample document, so it runs with no API, and an HTTP implementation reads the
   endpoint of ADR-0029. Both applications clean the document with the same contract.
4. **What hydrates and when.** The header and the first section are ready at once; the rest is in the HTML of the server
   and hydrates as it comes into view. A section of an unknown type is skipped.
5. **The theme without a flash.** The storefront applies the theme of the store from the document, and the choice of the
   visitor, light or dark, from a cookie the server reads.
6. **Only the home page**, and the page for an address that does not exist. Products are samples until there is an API.

## Alternatives considered

- **Separate copies of the sections in each application:** rejected, every change is made twice and the preview drifts
  from the store.
- **The sections in the UI System:** rejected, they are the design of a store, not controls of an application.
- **Catalog and product pages in 0.2.0:** postponed, they depend on the source of products, which is not decided.

## Consequences

- Positive: one drawing of each section, and a pair of applications that can be tried before there is an API.
- Negative: `store-preview` is taken apart, and the components a section uses must render on the server.
- Out of this version: cart, checkout, payments, catalog and product pages, the API, the database and Cloudflare.
