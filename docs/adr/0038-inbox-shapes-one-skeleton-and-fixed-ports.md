# ADR-0038: The inbox loads with the shape of each thread, one skeleton in the UI System and fixed ports

- Status: accepted
- Date: 2026-12-28
- Amends: ADR-0024 (what the UI System shows), ADR-0035 (the sample data of the inbox)

## Context

The screens could draw a loading thread from the shape its row announces, but the sample data never announced one, so Conversations and Mail loaded empty. The UI System showed two skeletons: `sa-skeleton`, a set of placeholder shapes, and the engine every screen uses. A backoffice and its store asked for the same port. The sign-in of both offered to delete the data of the site, which confused visitors.

## Decision

- **The list announces the thread.** Each row carries the shape of its last 20 messages: the length of every word, never the text. The screen fills its real bubbles with invisible text of that length. Without a shape it uses the one it saw last, or the last message of the row.
- **One skeleton in the UI System.** Its card shows `saSkeletonRegion`. `sa-skeleton` stays installed because the table draws with it when nobody announces its rows, and has no card.
- **Fixed ports.** The backoffice is served on 4200 and the storefront on 4201, in `angular.json`.
- **No "delete data" button** in either sign-in.
- **The business signs with its initials** in the chat and the mail, until `BUSINESS.photo` has a photo.

## Alternatives considered

- **Send the shapes with the session hints.** Rejected: the session does not know which thread will be opened, and every sign-in would carry all of them.
- **Remove `sa-skeleton`.** Rejected: it is public, and projects may use it.
- **Pass `--port` in the `start` script.** Rejected: `ng serve` on its own would still open the other port.

## Consequences

- **Positive.** A thread keeps the number, side and height of its bubbles when it arrives.
- **Negative.** An API that wants that fidelity computes the shapes; `chatShapes` and `mailShapes` are the reference.
- **Negative.** A project with the old skeleton card keeps it: the CLI does not rewrite a catalog it did not leave as it is.
