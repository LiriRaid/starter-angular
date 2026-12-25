/**
 * The native components a project can ask for by id (ADR-0011). They are data of the configuration:
 * the manifest of the engine reads them, never the other way round.
 */

/** The essential collection (16). */
export const ESSENTIAL_COMPONENT_IDS: readonly string[] = [
  'icon',
  'button',
  'input',
  'textarea',
  'checkbox',
  'toggle',
  'select',
  'avatar',
  'divider',
  'skeleton',
  'tooltip',
  'modal',
  'drawer',
  'toast',
  'tabs',
  'popover',
];

/** What "all the components" adds to the essential collection (23 more). */
export const EXTRA_COMPONENT_IDS: readonly string[] = [
  'table',
  'search',
  'datepicker',
  'section-nav',
  'selectable-item',
  'reorder-list',
  'preview',
  'image-upload',
  'media-preview',
  'theme-color-picker',
  'weekly-schedule',
  'carousel',
  'timeline',
  'site-header',
  'paginator',
  'skeleton-region',
  'page-hero',
  'kpi-grid',
  'donut',
  'thread-find',
  'conversation-card',
  'contact-panel',
  'composer',
];

/**
 * The components the UI System draws its own interface with (the switches of every card, the buttons
 * that open a modal or a panel). They are in the essential collection and in what the shell brings;
 * a project that lacks them gets them when the UI System is added.
 */
export const UI_SYSTEM_COMPONENT_IDS: readonly string[] = ['button', 'toggle'];

/** Components used by the Ecommerce backoffice's appearance editor and its store-section previews. */
export const ECOMMERCE_EDITOR_COMPONENT_IDS: readonly string[] = [
  'button',
  'image-upload',
  'input',
  'icon',
  'select',
  'textarea',
  'toggle',
  'modal',
  'tabs',
  'divider',
  'carousel',
  'search',
  'site-header',
  'timeline',
];

/** Every component (39), in the order of the list the wizard shows. */
export const ALL_COMPONENT_IDS: readonly string[] = [
  ...ESSENTIAL_COMPONENT_IDS,
  ...EXTRA_COMPONENT_IDS,
];

/** The components that only make sense as sections of a store or a public site. */
export const STORE_COMPONENT_IDS: readonly string[] = ['timeline', 'site-header'];

/** What a backoffice brings (37): every component but the ones of a store (ADR-0030). */
export const BACKOFFICE_COMPONENT_IDS: readonly string[] = ALL_COMPONENT_IDS.filter(
  (id) => !STORE_COMPONENT_IDS.includes(id),
);

/** The collection each kind of backoffice brings, with the UI System, when none is asked for. */
export const COMPONENTS_OF_BACKOFFICE = { backoffice: 'backoffice', ecommerce: 'all' } as const;

export interface ComponentsChoice {
  components: 'none' | 'recommended' | 'backoffice' | 'all' | 'custom';
  /** Only with `custom`. */
  componentList?: string[];
}

const sameSet = (a: readonly string[], b: readonly string[]): boolean =>
  a.length === b.length && a.every((id) => b.includes(id));

/**
 * How the ids ticked in a list are recorded: nothing is none, exactly the 16 essential ones (in any
 * order) the essential collection, all but the ones of a store the backoffice collection, all 39 all
 * of them, and anything else a custom selection.
 */
export function normalizeComponents(ids: readonly string[]): ComponentsChoice {
  const unique = [...new Set(ids)];
  if (unique.length === 0) return { components: 'none' };
  if (sameSet(unique, ESSENTIAL_COMPONENT_IDS)) return { components: 'recommended' };
  if (sameSet(unique, BACKOFFICE_COMPONENT_IDS)) return { components: 'backoffice' };
  if (sameSet(unique, ALL_COMPONENT_IDS)) return { components: 'all' };
  return { components: 'custom', componentList: unique };
}

/** The ids a recorded choice stands for. */
export function componentIdsOf(choice: {
  components: string;
  componentList?: readonly string[] | undefined;
}): readonly string[] {
  switch (choice.components) {
    case 'recommended':
      return ESSENTIAL_COMPONENT_IDS;
    case 'backoffice':
      return BACKOFFICE_COMPONENT_IDS;
    case 'all':
      return ALL_COMPONENT_IDS;
    case 'custom':
      return choice.componentList ?? [];
    default:
      return [];
  }
}

/** What the components profile takes: a collection, or the ids of a custom selection. */
export function componentSetOf(choice: {
  components: string;
  componentList?: readonly string[] | undefined;
}): 'recommended' | 'all' | readonly string[] {
  if (choice.components === 'all') return 'all';
  if (choice.components === 'recommended') return 'recommended';
  return componentIdsOf(choice);
}

/** Components needed by generated features, in addition to the developer's optional selection. */
export function componentSetForProject(
  choice: { components: string; componentList?: readonly string[] | undefined },
  backofficeKind: string,
): 'recommended' | 'all' | readonly string[] {
  const selected = componentSetOf(choice);
  if (backofficeKind !== 'ecommerce' || selected === 'all') return selected;
  return [...new Set([...componentIdsOf(choice), ...ECOMMERCE_EDITOR_COMPONENT_IDS])];
}
