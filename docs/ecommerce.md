# Ecommerce projects

Starter Angular generates two independent applications: a client-rendered ecommerce backoffice with an appearance editor, separate store palette, section catalog and live preview; and a Starter SSR storefront that renders a sample design using reusable sections, prerendering and incremental hydration.

When creating either backoffice interactively, the component picker offers the same three choices: the recommended 16 components, all 30, or none; the follow-up checklist lets the developer customize a non-empty choice. `--defaults` keeps the existing kind-specific collection. For the Ecommerce backoffice, choosing none excludes optional components but retains the native components imported by its appearance editor, so that editor remains functional. The SSR storefront remains separate and includes all components automatically.

```sh
sa new my-backoffice --defaults --backoffice-kind ecommerce --package-manager npm
sa new my-storefront --defaults --rendering starter-ssr --ssr-purpose ecommerce --package-manager npm
```

Add `--dry-run` to inspect the plan without creating files. Run each application from its own directory using the generated README. For concurrent development, use different ports, for example `npm start -- --port 4310` and `npm start -- --port 4410`.

## Integration boundary

These are starting points, **not a connected ecommerce platform**. The storefront starts with sample content; the backoffice design store is in memory by default. Saving does not automatically publish a shared store or persist across reloads. Implement and configure your own API, durable storage and publication flow and connect the generated contracts on both sides. Authentication, authorization, catalog, checkout, image storage and deployment also require application-specific work. Review the generated project documentation and source before connecting real data.

See [ADR-0030](adr/0030-backoffice-for-ecommerce-and-component-defaults.md) and [ADR-0032](adr/0032-the-storefront-follows-the-portfolio.md) for design context.
