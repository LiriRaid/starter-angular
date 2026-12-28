# ADR-0036: Where the inbox pieces live, `sa-button` on native buttons, and the project bulletin

- Status: accepted
- Date: 2026-12-27
- Amends: ADR-0035 (component catalogue and security of the adapters)

## Context

The composer and the contact panel of Conversations and Mail were first written as catalogue components behind a port of their own. Both read the chat service, so the port only repeated it. Screens and store sections also had native `<button>` elements with their own look (variant chips, thumbnails, accordion headers, drag handles, text links), outside the button component.

## Decision

- **Inbox pieces.** `sa-composer` and `sa-contact-panel` live in `shared/inbox` and read the inbox service. They are not in the component catalogue of `sa add`.
- **Buttons.** Every native `<button>` of a screen or a section carries `sa-button`: `<button sa-button>`, a directive of the button component. The element, its classes, attributes and events stay, so it looks the same. The internals of the `sa-` controls (tabs, toggle, select) do not change.
- **Project bulletin.** The backoffice carries a "Boletín del proyecto" page inside `/docs`, in Spanish, with the architecture, the technologies and the conventions of the generated project.
- **Security of what is generated.** The chat sends the key of a conversation in a header and asks for a file with its conversation; an outgoing mail is framed with a content policy of its own; and the HTTP adapters say what the server must check.

## Alternatives considered

- **Keep the composer and the panel in the catalogue.** Rejected: a component that needs the inbox is not reusable without it.
- **Leave the native buttons as they were.** Rejected: a generated project always builds its buttons with `sa-button`.
- **An `<sa-button>` element with no style of its own.** Rejected: the inner button does not take the encapsulated styles of the screen, so some twenty stylesheets would need `::ng-deep`.

## Consequences

- **Positive.** One way to write a button, and the catalogue only has components that work on their own.
- **Negative.** Whoever wants the composer outside the inbox has to bring `shared/inbox` with it.
