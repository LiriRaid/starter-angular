# ADR-0030: Backoffice for Ecommerce, and a default per component

- Status: accepted
- Date: 2026-12-15
- Deciders: project maintainer
- Refines: [ADR-0029](0029-layout-modes-as-runtime-variants-and-shared-design-preferences.md) (the design preferences
  shared by the platform), [ADR-0012](0012-ui-system-variants-and-synced-components.md) and
  [ADR-0025](0025-ui-system-modes-button-severities-filled-icons-and-avatar-scale.md) (the UI System)

## Context

The client-side backoffice already keeps its design for the whole platform (ADR-0029): the tabs Apariencia, Tema, UI and
Otros, saved through a `DESIGN_PREFERENCES_STORE`. Two things are missing. First, the UI tab changes global tokens
(radius, button size, density, font size), but the variants, modes and properties of each component are only shown:
nothing says "a button is `medium` and `outlined` by default" for the whole application. Second, the maintainer builds an
online store (a storefront, a backoffice, an API and a database, deployed to Cloudflare) and wants the look of the store
to be set from the backoffice and published, not edited in the storefront. A first attempt that put an editor in a
server-rendered storefront was discarded before it was released and does not exist in the history.

## Decision

1. **One project, one shell, one set of components.** Under client-side rendering the wizard offers _Backoffice_ and
   _Backoffice for Ecommerce_. They share the application shell, the layout and the components; they differ only in the
   design preferences page. The components are the same in a client-side and in a server-rendered application.
   _Amended 2026-12-20 by the maintainer:_ both CSR backoffice kinds ask which components to generate. The interactive
   picker starts with the recommended 16 essential components selected and offers the same three choices for both
   kinds: recommended, all 30 components, or none, followed by a checklist for custom changes. For the Ecommerce
   backoffice, none omits optional components but keeps those imported by its appearance editor. If the selection is not empty, the UI System is included
   unless explicitly disabled. `--defaults` keeps the existing kind-specific collection: 28 for a regular backoffice
   and all 30 for an ecommerce backoffice. The separate Starter SSR storefront still brings every component without
   asking, because it draws what the backoffice publishes.
2. **The extra tab.** _Backoffice_ keeps its tab Apariencia. _Backoffice for Ecommerce_ shows _Apariencia para
   Backoffice_ (the layout of today) and _Apariencia para Ecommerce_; Tema, UI and Otros are shared and do not change.
3. **Apariencia para Ecommerce** has three groups: _Secciones_, _Tema de la tienda_ and _Fondo_. A section is one card
   of an ordered list, taken from a closed registry of types (four images, carousel, catalog, two large images,
   gallery); it is dragged by a six-dot handle and a chevron opens its properties (text size, image size, the image).
   The square of an image (`sa-image-upload`) is its thumbnail and the button to upload it. Without a `MEDIA_UPLOADER`
   the photo is shown until the page is reloaded and is never saved in the document.
   Free HTML or CSS is never accepted, so this is a set of parameters and not a page builder. The theme takes the
   palette by role, the default mode (light or dark) and whether the visitor may switch it; the built-in colours can be
   disabled and custom ones added as an eleven-shade ramp.
   _Amended 2026-12-17 by the maintainer:_ there is one palette, for the backoffice and for the store. Its colours are
   turned off, added and deleted in the shared tab Tema, of both kinds of backoffice, and saved in the document under
   `palette`; `theme-palette.initial.ts` says the one a project starts with. Apariencia para Ecommerce only chooses from it:
   the main colour, the page, the header and the sections, for light and for dark, and the colours of one section. Texts and
   borders are worked out from the background so they can be read. _Fondo_ is the colour of the page, with no image.
4. **A default per component.** Every UI System card shows, at the top, the default variant, mode and properties of its
   component. Changing one changes the component wherever it is used without an explicit value, through a
   `SA_COMPONENT_DEFAULTS` token the components read; an explicit value always wins, and the global tokens stay. It
   applies to both kinds of backoffice.
5. **One versioned document.** The defaults and, for the ecommerce kind, the store theme and sections are saved in the
   same document and endpoint as the preferences of ADR-0029, validated and cleaned the way they are (valid values kept,
   the rest dropped). A consumer that finds a section type it does not know skips it, so the backoffice and the storefront
   can be updated at different times.
6. **Out of this version:** the server-rendered storefront, the cart and checkout, the Cloudflare Worker, the API, the
   database and the payments. The CLI documents the endpoints and the change notice in a guide; the maintainer builds
   the API (Supabase) and the Worker apart.
7. **Release.** 0.2.0 is installed globally from the local build first and published to npm only when it is complete,
   because 0.2.x patches may follow.

## Alternatives considered

- **Editing the store in the storefront:** rejected, it needs a deploy for each change and puts an editor on a public
  site.
- **A server-rendered backoffice for the store:** rejected, it is behind a login and the shell is client-side only.
- **Its own Tema and UI tabs for the store:** rejected, it duplicates the tab the maintainer wants equal in both.
- **A second document and endpoint for the store:** rejected, the API and the Worker would read two resources and publish
  them apart.
- **A free page builder:** rejected, it is outside the scope of the project and impossible to validate.

## Consequences

- Positive: one design, one place to set it, and both projects can be generated and compared.
- Negative: the defaults touch every component that has variants; the section components will exist in two projects, so
  the document carries a version and a later `sa doctor` can compare them.
- Follow-up, for the storefront version: the server-render fixes of the components; the light or dark mode read from a
  cookie in the server, with an early script so the page does not flash; the prefetch of the hydrated sections after the
  first interaction; and the choice of `Prerender` or `Server` for each route.
