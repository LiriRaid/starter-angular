# ADR-0034: Ecommerce appearance as a standalone feature

- Status: accepted
- Date: 2026-12-19
- Supersedes: the extra-tab placement in ADR-0030

## Context

The ecommerce editor includes section editing, previews, store colours and image controls. A tab inside the backoffice's design-preferences page no longer gives this separate task a clear entry point. The normal backoffice must not acquire ecommerce-only features.

## Decision

Generate ecommerce appearance as its own feature under `features/store-appearance`, with a route and sidebar entry only in backoffice-for-ecommerce projects. Preserve existing design-document keys, section IDs and saved values. Reuse the shared section renderer and SA components; do not connect Supabase, authentication, storage or a Worker during generation. Image framing must be editable with pointer and keyboard, with independent desktop and mobile settings and the same rendering in preview and storefront.

## Alternatives considered

- Keep the editor as a tab: rejected because it obscures a distinct, growing workflow.
- Give every backoffice the feature: rejected because normal backoffice applications do not need ecommerce sections.

## Consequences

The generator, route tree, navigation, tests and existing preview applications must be updated together. The existing persisted document remains compatible. An image-library entry without a storage provider must disclose that it is not connected; actual persistence and publication are application integration work.
