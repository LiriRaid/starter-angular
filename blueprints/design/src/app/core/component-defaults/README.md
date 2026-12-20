# core/component-defaults

The default of each `sa-` component: what a component does when the code that uses it does not say, for the whole
application. A button that is `small` and `outlined` everywhere, an input that is `in`, without writing it on each one.

```
component-defaults/
  component-defaults.ts       the schema, sanitizeComponentDefaults(), ComponentDefaultsService, SA_COMPONENT_DEFAULTS
  component-defaults.spec.ts
```

## How a component reads it

An explicit value always wins; the default only fills the input the caller left out; and with no default the component
keeps its own value, so adding this changes nothing until a default is set.

```ts
readonly size = input<ButtonSize | undefined>(undefined);
private readonly defaults = injectComponentDefaults<{ size: ButtonSize }>('button');
readonly effectiveSize = computed(() => this.size() ?? this.defaults().size ?? 'medium');
```

`SA_COMPONENT_DEFAULTS` is a signal of the defaults in force (`{ button: { size: 'small' } }`). By default it is the one of
`ComponentDefaultsService`; a project that draws its components with fixed defaults provides its own.

## What can be a default

`COMPONENT_DEFAULTS_SCHEMA` lists, for each component, the inputs that accept a default and the values each may take.
`sanitizeComponentDefaults()` keeps only that, the way the design preferences keep only the valid values: a component, an
input or a value that is not in the list is dropped, and an old or edited document never gives a component something it
does not understand. A component enters the schema when it reads its default.

## Who sets it

`DesignPreferencesService` (`core/design-preferences`) keeps the defaults in the document of the platform, in
`preferences.componentDefaults`, and puts them here every time they change, so every component that reads them follows at
once. The UI System tab shows and changes the default of each card.
