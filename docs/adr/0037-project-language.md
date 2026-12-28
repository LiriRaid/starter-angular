# ADR-0037: The generated project comes whole in Spanish or in English

- Status: accepted
- Date: 2026-12-28
- Amends: ADR-0036 (the language of the project bulletin)

## Context

The generated applications had their screens in Spanish and most of their documentation, comments and test names in English. The project started in Spanish and its community also needs English, and a team reads one language, not a mix.

## Decision

- **One choice.** `language` (`es` or `en`, `es` by default) is an option like the others: wizard, flag, configuration file, `sa list` and `sa info`.
- **Translated when it is generated.** The blueprints are written in Spanish. `blueprints/i18n/en/<blueprint>.json` gives the English of each line that changes, keyed by the Spanish line without its indentation; generating in English replaces those lines. The generated project carries one language and no translation library.
- **The same code.** Identifiers, routes and storage keys do not change with the language. Routes are in English in both.
- **Kept complete by a test.** `translate.spec.ts` fails when a translation points to a line that no longer exists, when Spanish is left in the English version and when English prose is left in the Spanish one.

## Alternatives considered

- **An i18n library in the generated project.** Rejected: it adds a runtime dependency and two languages of text to an application that speaks one, and does not reach comments, guides or tests.
- **Two copies of the blueprints.** Rejected: every change would be made twice and the copies would drift apart.

## Consequences

- **Positive.** A project reads in one language from the login to its guides.
- **Negative.** Changing a line of a blueprint that has a translation means changing its entry in the catalogue; the test says which.
- **Limit.** The check for leftover Spanish works with letters and a list of words: a new word outside the list is found by reading the English project.
