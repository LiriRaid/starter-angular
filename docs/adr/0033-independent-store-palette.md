# ADR-0033: La paleta de Ecommerce es independiente de la del backoffice

- Status: accepted
- Date: 2026-12-18
- Deciders: project maintainer
- Refines: [ADR-0030](0030-backoffice-for-ecommerce-and-component-defaults.md), [ADR-0032](0032-the-storefront-follows-the-portfolio.md)

## Context

The ecommerce appearance preview and storefront previously read the backoffice `palette` field. Disabling or changing a backoffice color therefore changed the colors offered to the store, even though the two applications have different appearance settings. Existing store references and storefront documents still need to render during migration.

## Decision

Add an independent `storePalette` document part, edited in the ecommerce backoffice's Theme tab and reused by the ecommerce section selectors and SSR storefront. On first load without `storePalette`, copy the current `palette` once; future edits never write to the backoffice palette. Reset restores the shared palette factory defaults, matching the backoffice palette editor. Preserve an explicit `backoffice:<group>:<key>` selector for a store section that intentionally uses a published backoffice color. The storefront accepts legacy `palette` documents as a migration fallback and prefers `storePalette` when present. The ordinary backoffice variant does not include the ecommerce editor.

## Alternatives considered

- Keep one palette and filter the backoffice swatches: rejected because changing one app would continue to affect the other.
- Start the ecommerce palette empty: rejected because existing store references and colors would be lost or need manual reassignment.
- Duplicate the palette editor UI: rejected because the existing editor already uses reusable `sa-*` controls and can accept an independent palette source.

## Consequences

- Positive: backoffice theme colors no longer drive store palette choices or storefront rendering unless a section explicitly references a backoffice color.
- Negative: until the first save of the new `storePalette`, older published documents use their legacy `palette` as a fallback.
- Follow-up: the generated storefront's `STORE_DOCUMENT_SOURCE` integration must publish both `storePalette` and `backofficePalette` when the app is connected to the backoffice API.
