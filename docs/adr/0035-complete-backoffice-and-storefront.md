# ADR-0035: The generated backoffice and storefront are complete applications, ready to connect

- Status: accepted
- Date: 2026-12-25
- Amends: ADR-0030 (pages and components of a generated backoffice), ADR-0032 (scope of the generated storefront)

## Context

Up to 0.2.3 a generated backoffice brought sample pages (Dashboard, Users, Reports, Settings) with fixed data, and the storefront was a home page. A team that starts a real product rebuilds the same screens every time: metrics, orders, customers, roles, permissions, conversations, mail and login on one side; product, cart, checkout, account and chat on the other. Those screens can be generated, as long as no business and no backend come with them.

## Decision

Release 0.2.4 generates both kinds of backoffice and the storefront as finished applications, with the following rules:

- **Business data stays in the generated project.** The generator ships each domain behind a port (an abstract service or an `InjectionToken`). By default it binds a stateful in-memory implementation with Spanish sample data that reacts to every action: approving an order changes its state, and creating a role lists it. Next to it sits an HTTP adapter whose short comments name the endpoint to connect. No backend, database or provider is ever generated.
- **Pages.** The backoffice gets Metrics, Notifications, Users, Roles, Permissions, Orders, Customers, Products, Conversations, Mail, Login with a guard and single session, and Design preferences. Ecommerce Appearance and the Image library are added only for a backoffice for ecommerce.
- **Placement.**
  - Domain services follow the screaming convention: each domain lives in its feature (`features/<domain>/services`).
  - A contract that two or more features use goes to `shared/<domain>` (for example `shared/orders`, `shared/products`).
  - `core` keeps the infrastructure: session, theme, navigation and the single HTTP client.
  - Every reusable component lives in `shared/components` and receives data through inputs and outputs, never through a business service.
- **Components.** `sa-donut`, `sa-kpi-grid`, `sa-page-hero`, `sa-paginator`, `sa-skeleton-region`, `sa-conversation-card`, `sa-thread-find` and `sa-chip` join the catalogue, which goes from 30 to 38. The existing ones keep the contracts of the UI System variants and the component defaults (ADR-0025, ADR-0030).
- **Quality of the generated code.** One request client; no imports between features; `sa-*` controls instead of native ones (a hidden file input is allowed); no dead code; SSR guards where the browser is needed; strict TypeScript.
- **Language.** Every generated text is Spanish, the plain backoffice included.
- **Currency.** One constant, chosen from a list, gives the symbol of the prices and the code search engines read.
- **Storefront.** The storefront grows from a home page to product, brand, cart, checkout, account (sign-in, profile, orders, addresses), chat and SEO. Each part uses the same port rule, and payment and delivery are ports with a commented example.

## Alternatives considered

- **Keep the 0.2.x pages and only update the components.** Rejected: every new project would rebuild the same orders, roles and permissions by hand.
- **HTTP services with no sample data.** Rejected: a new project would show empty or failing pages until a backend exists.
- **Generate a backend too.** Rejected: it would tie every project to one provider, and the CLI is for the community.
- **Domain services in `core/<domain>`.** Rejected: it contradicts the screaming convention of the generator (`core/README.md`).

## Consequences

- **Positive.** A generated backoffice is a finished product whose only missing part is the backend. The two backoffice kinds share everything except Appearance and the Image library.
- **Negative.** The generated tree changes almost entirely and grows. `sa add` on a project made with an earlier 0.2.x does not copy again a component it already has, so new pieces may need the files the changelog names.
- **Follow-up.** 0.2.5 adds the language of the project ([ADR-0037](0037-project-language.md)). 0.2.6 finishes the loading of the inbox and the details of both applications ([ADR-0038](0038-inbox-shapes-one-skeleton-and-fixed-ports.md)) and is the last published version.
