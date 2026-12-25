import { DOCUMENT } from '@angular/common';
import { DestroyRef, Injectable, computed, inject, signal } from '@angular/core';
import {
  ComponentDefaultsService,
  sameComponentDefaults,
  sanitizeComponentDefaults,
  type ComponentDefaults,
} from '@core/component-defaults/component-defaults';
import { DEFAULT_PRIMARY_COLOR_KEY, DEFAULT_SURFACE_COLOR_KEY } from '@core/theme/theme-palettes';
import { ThemeService } from '@core/theme/theme.service';
import { DESIGN_CHANGE_NOTIFIER, type DesignChange } from './design-change-notifier';
import { DESIGN_PREFERENCES_STORE } from './design-preferences.store';
import {
  DEFAULT_LAYOUT_MODE,
  isEnabledLayoutMode,
  layoutTraits,
  type LayoutModeId,
  type LayoutTraits,
} from './layout-modes';

export type UiRadius = 'sharp' | 'soft' | 'default' | 'rounded';
export type UiButtonSize = 'small' | 'medium' | 'large';
export type UiDensity = 'compact' | 'normal' | 'wide';
export type UiFontSize = 'small' | 'normal' | 'large';

/** Lo que la página de preferencias de diseño cambia en tiempo real. El tema y los colores los guarda `ThemeService`. */
export interface DesignPreferences {
  readonly layout: LayoutModeId;
  readonly radius: UiRadius;
  readonly buttonSize: UiButtonSize;
  readonly density: UiDensity;
  readonly fontSize: UiFontSize;
  readonly showBreadcrumb: boolean;
  readonly animations: boolean;
  /** The default of each component, by input (ADR-0030); empty means every component keeps its own. */
  readonly componentDefaults: ComponentDefaults;
}

export const DEFAULT_DESIGN_PREFERENCES: DesignPreferences = {
  layout: DEFAULT_LAYOUT_MODE,
  radius: 'default',
  buttonSize: 'medium',
  density: 'normal',
  fontSize: 'normal',
  showBreadcrumb: true,
  animations: true,
  componentDefaults: {},
};

/**
 * Una parte del documento que lleva otro servicio bajo su propia clave (las secciones de la tienda, por ejemplo).
 * Se registra al inyectarse: recibe lo guardado en su clave, cuenta para "Hay cambios sin guardar", se guarda en el
 * mismo documento y vuelve a lo de fábrica con el "Restablecer" de su pestaña (`scope`).
 */
export interface DesignDocumentPart {
  readonly key: string;
  /** La pestaña de la página de preferencias que la edita: su "Restablecer" la incluye. */
  readonly scope?: string;
  /** Lo guardado bajo su clave, sin validar, o `undefined` si el documento no la tiene. */
  load(stored: unknown): void;
  value(): unknown;
  hasChanges(): boolean;
  markSaved(): void;
  reset(): void;
}

/** Lo que edita cada pestaña de la página de preferencias, y por lo tanto lo que devuelve a fábrica su "Restablecer". */
export const DESIGN_SCOPES: Readonly<Record<string, readonly (keyof DesignPreferences)[]>> = {
  appearance: ['layout'],
  theme: [],
  ui: ['buttonSize', 'radius', 'density', 'fontSize', 'componentDefaults'],
  other: ['showBreadcrumb', 'animations'],
};

/** Cada token es un multiplicador de la variable CSS que lo aplica (ver `design-preferences-styles.css`). */
export const RADIUS_SCALE: Record<UiRadius, number> = {
  sharp: 0.25,
  soft: 0.6,
  default: 1,
  rounded: 1.6,
};
export const BUTTON_SCALE: Record<UiButtonSize, number> = { small: 0.9, medium: 1, large: 1.1 };
export const DENSITY_SCALE: Record<UiDensity, number> = { compact: 0.875, normal: 1, wide: 1.125 };
export const FONT_SCALE: Record<UiFontSize, number> = { small: 0.875, normal: 1, large: 1.125 };

/** How long the application waits for the store before it starts with the defaults. */
export const LOAD_TIMEOUT_MS = 5000;

/** The value when it is one of the keys of `allowed` (its own, not the ones of Object.prototype), else the fallback. */
const oneOf = <T extends string>(value: unknown, allowed: Record<T, unknown>, fallback: T): T =>
  typeof value === 'string' && Object.hasOwn(allowed, value) ? (value as T) : fallback;

const flag = (value: unknown, fallback: boolean): boolean =>
  typeof value === 'boolean' ? value : fallback;

/** Keeps only valid values, so an old or edited document never breaks the page. */
const sanitize = (document: unknown): DesignPreferences => {
  const stored = (typeof document === 'object' && document !== null ? document : {}) as Partial<
    Record<keyof DesignPreferences, unknown>
  >;
  return {
    layout: isEnabledLayoutMode(stored.layout) ? stored.layout : DEFAULT_DESIGN_PREFERENCES.layout,
    radius: oneOf(stored.radius, RADIUS_SCALE, DEFAULT_DESIGN_PREFERENCES.radius),
    buttonSize: oneOf(stored.buttonSize, BUTTON_SCALE, DEFAULT_DESIGN_PREFERENCES.buttonSize),
    density: oneOf(stored.density, DENSITY_SCALE, DEFAULT_DESIGN_PREFERENCES.density),
    fontSize: oneOf(stored.fontSize, FONT_SCALE, DEFAULT_DESIGN_PREFERENCES.fontSize),
    showBreadcrumb: flag(stored.showBreadcrumb, DEFAULT_DESIGN_PREFERENCES.showBreadcrumb),
    animations: flag(stored.animations, DEFAULT_DESIGN_PREFERENCES.animations),
    componentDefaults: sanitizeComponentDefaults(stored.componentDefaults),
  };
};

const sameAs = (a: DesignPreferences, b: DesignPreferences): boolean =>
  (Object.keys(a) as (keyof DesignPreferences)[]).every((key) =>
    key === 'componentDefaults'
      ? sameComponentDefaults(a.componentDefaults, b.componentDefaults)
      : a[key] === b[key],
  );

/**
 * El diseño de la plataforma (ADR-0029). Lo que ve cada usuario es el documento que guarda `DESIGN_PREFERENCES_STORE`;
 * el administrador lo cambia desde la página de preferencias y `DESIGN_CHANGE_NOTIFIER` avisa a los demás, que lo
 * ven al recargar. Nada de esto usa el almacenamiento del navegador.
 */
@Injectable({ providedIn: 'root' })
export class DesignPreferencesService {
  private readonly document = inject(DOCUMENT);
  private readonly themeService = inject(ThemeService);
  private readonly componentDefaults = inject(ComponentDefaultsService);
  private readonly store = inject(DESIGN_PREFERENCES_STORE);
  private readonly notifier = inject(DESIGN_CHANGE_NOTIFIER);

  /** Lo que se ve ahora: cada cambio se aplica al instante. */
  readonly preferences = signal<DesignPreferences>(DEFAULT_DESIGN_PREFERENCES);
  private readonly saved = signal<DesignPreferences>(DEFAULT_DESIGN_PREFERENCES);

  private readonly parts = signal<readonly DesignDocumentPart[]>([]);
  /** Lo que el documento guardado trae y este servicio no conoce: se devuelve tal cual al guardar. */
  private stored: Record<string, unknown> = {};

  /** Hay cambios que "Guardar cambios" todavía no persistió. */
  readonly hasChanges = computed(
    () =>
      !sameAs(this.preferences(), this.saved()) || this.parts().some((part) => part.hasChanges()),
  );

  /** Los rasgos del layout actual: los componentes del shell los leen para decidir qué dibujan. */
  readonly layoutTraits = computed<LayoutTraits>(() => layoutTraits(this.preferences().layout));

  /** Quien puede guardar lo decide el store. */
  readonly canSave = computed(() => this.store.canSave());

  private readonly announcedVersionState = signal<string | null>(null);
  /** La versión del diseño que otra persona guardó y que esta pestaña todavía no ve; `null` si no hay ninguna. */
  readonly announcedVersion = this.announcedVersionState.asReadonly();
  /** Otra persona guardó un diseño distinto del que se está viendo: hay que recargar la página para verlo. */
  readonly updateAvailable = computed(() => this.announcedVersionState() !== null);

  private readonly saveFailedState = signal(false);
  /** El último intento de guardar no llegó a la plataforma. */
  readonly saveFailed = this.saveFailedState.asReadonly();

  /** La versión del documento que se aplicó o se guardó desde esta pestaña. */
  private version = '';
  private saving: Promise<boolean> = Promise.resolve(true);

  constructor() {
    inject(DestroyRef).onDestroy(() => this.notifier.disconnect());
  }

  /** Carga el diseño de la plataforma al arrancar la aplicación y empieza a escuchar sus cambios. */
  async initialize(): Promise<void> {
    const loaded = await this.load();
    this.stored =
      typeof loaded?.preferences === 'object' && loaded.preferences !== null
        ? (loaded.preferences as Record<string, unknown>)
        : {};
    for (const part of this.parts()) part.load(this.stored[part.key]);
    const stored = sanitize(loaded?.preferences);
    this.version = loaded?.version ?? '';
    this.saved.set(stored);
    this.preferences.set(stored);
    this.apply(stored);
    this.notifier.connect((change) => this.onChange(change));
  }

  /** Suma una parte del documento y le da lo que ya está guardado en su clave. */
  register(part: DesignDocumentPart): void {
    if (this.parts().includes(part)) return;
    this.parts.update((parts) => [...parts, part]);
    part.load(this.stored[part.key]);
  }

  set<K extends keyof DesignPreferences>(key: K, value: DesignPreferences[K]): void {
    const next = {
      ...this.preferences(),
      [key]: key === 'componentDefaults' ? sanitizeComponentDefaults(value) : value,
    };
    this.preferences.set(next);
    this.apply(next);
  }

  /**
   * Guarda lo que se ve ahora para toda la plataforma; los demás reciben el aviso de que el diseño cambió. Dice si se
   * guardó (`null` si este usuario no puede guardar): el aviso lo da la pantalla, con sus palabras.
   */
  async save(): Promise<boolean | null> {
    if (!this.canSave()) return null;
    this.saving = this.persist(this.preferences(), this.parts());
    return this.saving;
  }

  /**
   * Vuelve a los valores de fábrica lo de una pestaña (`DESIGN_SCOPES`, el tema en `theme` y las partes con ese `scope`);
   * sin `scope`, todo. Si el store lo permite lo guarda, y solo eso: los cambios sin guardar de las otras pestañas
   * siguen en pantalla y sin guardar.
   */
  async reset(scope?: string): Promise<boolean | null> {
    const keys =
      scope === undefined
        ? (Object.keys(DEFAULT_DESIGN_PREFERENCES) as (keyof DesignPreferences)[])
        : (DESIGN_SCOPES[scope] ?? []);
    const parts = this.parts().filter((part) => scope === undefined || part.scope === scope);
    const defaults = Object.fromEntries(
      keys.map((key) => [key, DEFAULT_DESIGN_PREFERENCES[key]]),
    ) as Partial<DesignPreferences>;
    this.preferences.update((current) => ({ ...current, ...defaults }));
    this.apply(this.preferences());
    if (scope === undefined || scope === 'theme') {
      this.themeService.setMode('light');
      this.themeService.applyColor(DEFAULT_PRIMARY_COLOR_KEY);
      this.themeService.applySurface(DEFAULT_SURFACE_COLOR_KEY);
    }
    for (const part of parts) part.reset();
    if (!this.canSave() || (keys.length === 0 && parts.length === 0)) return null;
    // Un guardado en curso termina antes: lo que se restablece se suma a lo que él dejó guardado.
    const completion = this.saving.then(() => this.persist({ ...this.saved(), ...defaults }, parts));
    this.saving = completion;
    return completion;
  }

  /** Recarga la página para ver el diseño nuevo. */
  reload(): void {
    this.document.defaultView?.location.reload();
  }

  private async load() {
    let timer: ReturnType<typeof setTimeout> | undefined;
    const timeout = new Promise<null>(
      (resolve) => (timer = setTimeout(() => resolve(null), LOAD_TIMEOUT_MS)),
    );
    try {
      return await Promise.race([this.store.load(), timeout]);
    } catch {
      return null;
    } finally {
      clearTimeout(timer);
    }
  }

  /** Guarda estas preferencias y el valor de estas partes; las demás partes quedan como están guardadas. */
  private async persist(
    preferences: DesignPreferences,
    parts: readonly DesignDocumentPart[],
  ): Promise<boolean> {
    try {
      const document = {
        ...this.stored,
        ...preferences,
        ...Object.fromEntries(parts.map((part) => [part.key, part.value()])),
      };
      const saved = await this.store.save(document);
      this.version = saved.version;
      this.stored = document;
      this.saved.set(preferences);
      for (const part of parts) part.markSaved();
      this.saveFailedState.set(false);
      return true;
    } catch {
      this.saveFailedState.set(true);
      return false;
    }
  }

  /** El propio guardado también llega por el notifier: se espera a que termine para no avisarle a quien lo hizo. */
  private onChange(change: DesignChange): void {
    void this.saving.then(() => {
      if (change.version !== this.version) this.announcedVersionState.set(change.version);
    });
  }

  private apply(preferences: DesignPreferences): void {
    const root = this.document.documentElement;
    const style = root.style;
    style.setProperty('--sa-ui-radius-scale', String(RADIUS_SCALE[preferences.radius]));
    style.setProperty('--sa-ui-button-scale', String(BUTTON_SCALE[preferences.buttonSize]));
    style.setProperty('--sa-ui-density-scale', String(DENSITY_SCALE[preferences.density]));
    style.setProperty('--sa-ui-font-scale', String(FONT_SCALE[preferences.fontSize]));
    // Attributes, not `dataset`: the DOM of the server renderer has no `dataset`.
    root.setAttribute('data-animations', preferences.animations ? 'on' : 'off');
    // The stylesheets of the shell read these: `html[data-layout-traits~='compact']`.
    const traits = layoutTraits(preferences.layout);
    root.setAttribute('data-layout', preferences.layout);
    // The components read the defaults from this service (`SA_COMPONENT_DEFAULTS`), so they follow it at once.
    this.componentDefaults.set(preferences.componentDefaults);
    root.setAttribute(
      'data-layout-traits',
      (Object.keys(traits) as (keyof LayoutTraits)[]).filter((trait) => traits[trait]).join(' '),
    );
  }
}
