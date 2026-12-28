import { Injectable, InjectionToken, Signal, computed, inject, signal } from '@angular/core';

/** Lo que puede ser un valor por defecto: el valor de una entrada de un componente. */
export type ComponentDefaultValue = string | number | boolean;

/** Los valores de un componente, por entrada (`{ size: 'small' }`). */
export type ComponentDefaultsOf = Readonly<Record<string, ComponentDefaultValue>>;

/** Los valores de la aplicación, por componente (`{ button: { size: 'small' } }`). */
export type ComponentDefaults = Readonly<Record<string, ComponentDefaultsOf>>;

/**
 * Lo que puede ser un valor por defecto: para cada componente, las entradas que lo admiten y los valores que puede tomar
 * cada una. Es lo único que deja pasar `sanitizeComponentDefaults`, así un documento editado o viejo nunca
 * le da a un componente un valor que no entiende. Un componente entra en la lista cuando lee su valor por defecto; el que
 * tiene un componente cuando no hay ninguno fijado no forma parte de ella: sin entrada significa "el propio del componente".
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
 * Conserva solo los valores que permite el esquema: los componentes que lista, las entradas de cada uno y los valores que
 * permite en cada entrada. Solo cuentan las propiedades propias, así nada viene de `Object.prototype`, y el resultado no comparte
 * nada con lo recibido.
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

/** Si dos conjuntos de valores dicen lo mismo, sea cual sea el orden de sus claves. */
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
 * Los valores por defecto de la aplicación. Las preferencias de diseño ponen aquí lo que dice el documento de la plataforma, así
 * un cambio se ve al momento en cada componente que lo lee; un componente lo lee por `SA_COMPONENT_DEFAULTS`.
 */
@Injectable({ providedIn: 'root' })
export class ComponentDefaultsService {
  private readonly state = signal<ComponentDefaults>({});

  /** Los valores en vigor; vacío mientras nadie haya fijado ninguno, y entonces cada componente conserva el suyo. */
  readonly defaults = this.state.asReadonly();

  /** Reemplaza los valores con los válidos de `value`; lo que ya no está vuelve al del componente. */
  set(value: unknown): void {
    const next = sanitizeComponentDefaults(value);
    if (!sameComponentDefaults(this.state(), next)) this.state.set(next);
  }

  /** Los valores de un componente. */
  of(component: string): ComponentDefaultsOf {
    return this.state()[component] ?? EMPTY;
  }
}

/**
 * Lo que leen los componentes: una señal de los valores en vigor. Un proyecto que dibuja sus componentes con valores fijos
 * (una tienda que no carga el documento) provee la suya.
 */
export const SA_COMPONENT_DEFAULTS = new InjectionToken<Signal<ComponentDefaults>>(
  'SA_COMPONENT_DEFAULTS',
  {
    providedIn: 'root',
    factory: () => inject(ComponentDefaultsService).defaults,
  },
);

/**
 * Los valores de un componente como señal, para usarlos cuando quien lo usa no puso la entrada:
 * `this.size() ?? defaults().size ?? 'medium'`. `T` es la forma que permite el esquema para ese componente; el valor solo
 * cambia cuando cambian los de ese componente. Llámalo en un contexto de inyección.
 */
export function injectComponentDefaults<T extends ComponentDefaultsOf = ComponentDefaultsOf>(
  component: string,
): Signal<Partial<T>> {
  const all = inject(SA_COMPONENT_DEFAULTS);
  return computed(() => (all()[component] ?? EMPTY) as Partial<T>, {
    equal: (a, b) => sameInputs(a as ComponentDefaultsOf, b as ComponentDefaultsOf),
  });
}
