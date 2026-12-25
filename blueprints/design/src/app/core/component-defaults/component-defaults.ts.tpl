import { Injectable, InjectionToken, Signal, computed, inject, signal } from '@angular/core';

/** What a default can be: the value of one input of a component. */
export type ComponentDefaultValue = string | number | boolean;

/** The defaults of one component, by input (`{ size: 'small' }`). */
export type ComponentDefaultsOf = Readonly<Record<string, ComponentDefaultValue>>;

/** The defaults of the application, by component (`{ button: { size: 'small' } }`). */
export type ComponentDefaults = Readonly<Record<string, ComponentDefaultsOf>>;

/**
 * What can be a default (ADR-0030): for each component, the inputs it accepts one for and the values each of them may
 * take. It is the only thing `sanitizeComponentDefaults` lets through, so a document that was edited or is old never
 * gives a component a value it does not understand. A component enters the list when it reads its default; the value
 * a component has when no default is set is not part of it: no entry means "the component's own".
 */
export const COMPONENT_DEFAULTS_SCHEMA: Readonly<
  Record<string, Readonly<Record<string, readonly ComponentDefaultValue[]>>>
> = {
  button: {
    size: ['xsmall', 'small', 'medium', 'high', 'large'],
    severity: ['primary', 'secondary', 'success', 'info', 'warn', 'help', 'danger', 'contrast'],
    variant: ['outlined', 'text', 'dashed'],
  },
  input: { variant: ['on', 'in', 'over'] },
  select: { variant: ['on', 'in', 'over', 'compact'] },
  textarea: { variant: ['on', 'in', 'over'] },
  datepicker: { variant: ['on', 'in', 'over'] },
  drawer: {
    position: ['left', 'right', 'top', 'bottom', 'full'],
    density: ['comfortable', 'compact'],
  },
  tooltip: { tooltipPosition: ['top', 'bottom', 'left', 'right'] },
  tabs: { variant: ['default', 'pills'], size: ['default', 'compact'] },
  avatar: { shape: ['circle', 'rounded'] },
  divider: { type: ['solid', 'dashed', 'dotted'] },
  popover: {
    position: ['top', 'right', 'left', 'bottom'],
    triggerSize: ['small', 'medium', 'high'],
    triggerVariant: ['outlined', 'text'],
  },
};

const EMPTY: ComponentDefaultsOf = Object.freeze({});

const isRecord = (value: unknown): value is Record<string, unknown> =>
  typeof value === 'object' && value !== null && !Array.isArray(value);

/**
 * Keeps only the defaults the schema allows: the components it lists, the inputs it lists for each and the values it
 * allows for each input. Only own properties count, so nothing comes from `Object.prototype`, and the result shares
 * nothing with what it received.
 */
export function sanitizeComponentDefaults(value: unknown): ComponentDefaults {
  if (!isRecord(value)) return {};
  const cleaned: Record<string, ComponentDefaultsOf> = {};
  for (const [component, inputs] of Object.entries(COMPONENT_DEFAULTS_SCHEMA)) {
    const stored = Object.hasOwn(value, component) ? value[component] : undefined;
    if (!isRecord(stored)) continue;
    const kept: Record<string, ComponentDefaultValue> = {};
    for (const [input, allowed] of Object.entries(inputs)) {
      const candidate = Object.hasOwn(stored, input) ? stored[input] : undefined;
      if (typeof candidate !== 'undefined' && allowed.includes(candidate as ComponentDefaultValue))
        kept[input] = candidate as ComponentDefaultValue;
    }
    if (Object.keys(kept).length > 0) cleaned[component] = kept;
  }
  return cleaned;
}

const sameInputs = (a: ComponentDefaultsOf, b: ComponentDefaultsOf): boolean => {
  const keys = Object.keys(a);
  return (
    keys.length === Object.keys(b).length &&
    keys.every((key) => Object.hasOwn(b, key) && a[key] === b[key])
  );
};

/** Whether two sets of defaults say the same, whatever the order of their keys. */
export function sameComponentDefaults(a: ComponentDefaults, b: ComponentDefaults): boolean {
  const components = Object.keys(a);
  return (
    components.length === Object.keys(b).length &&
    components.every(
      (component) => Object.hasOwn(b, component) && sameInputs(a[component], b[component]),
    )
  );
}

/**
 * The defaults of the application (ADR-0030). The design preferences put here what the document of the platform says, so
 * a change shows at once in every component that reads it; a component reads it through `SA_COMPONENT_DEFAULTS`.
 */
@Injectable({ providedIn: 'root' })
export class ComponentDefaultsService {
  private readonly state = signal<ComponentDefaults>({});

  /** The defaults in force; empty while nobody has set one, and then every component keeps its own. */
  readonly defaults = this.state.asReadonly();

  /** Replaces the defaults with the valid ones of `value`; what is no longer there goes back to the component. */
  set(value: unknown): void {
    const next = sanitizeComponentDefaults(value);
    if (!sameComponentDefaults(this.state(), next)) this.state.set(next);
  }

  /** The defaults of one component. */
  of(component: string): ComponentDefaultsOf {
    return this.state()[component] ?? EMPTY;
  }
}

/**
 * What the components read: a signal of the defaults in force. A project that draws its components with fixed defaults
 * (a storefront that does not load the document) provides its own.
 */
export const SA_COMPONENT_DEFAULTS = new InjectionToken<Signal<ComponentDefaults>>(
  'SA_COMPONENT_DEFAULTS',
  {
    providedIn: 'root',
    factory: () => inject(ComponentDefaultsService).defaults,
  },
);

/**
 * The defaults of one component as a signal, to use as the fallback of an input the caller did not set:
 * `this.size() ?? defaults().size ?? 'medium'`. `T` is the shape the schema allows for that component; the value only
 * changes when the defaults of this component do. Call it in an injection context.
 */
export function injectComponentDefaults<T extends ComponentDefaultsOf = ComponentDefaultsOf>(
  component: string,
): Signal<Partial<T>> {
  const all = inject(SA_COMPONENT_DEFAULTS);
  return computed(() => (all()[component] ?? EMPTY) as Partial<T>, {
    equal: (a, b) => sameInputs(a as ComponentDefaultsOf, b as ComponentDefaultsOf),
  });
}
