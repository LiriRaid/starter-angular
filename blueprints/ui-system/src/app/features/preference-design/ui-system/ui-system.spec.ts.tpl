import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { reflectComponentType, type Type } from '@angular/core';
import {
  SaAvatar, // uis(avatar)
  SaButton,
  SaCheckbox, // uis(checkbox)
  SaDivider, // uis(divider)
  SaDrawer, // uis(drawer)
  SaIcon, // uis(icon)
  SaInput, // uis(input)
  SaModal, // uis(modal)
  SaPopover, // uis(popover)
  SaSelect, // uis(select)
  SaTabs, // uis(tabs)
  SaTextarea, // uis(textarea)
  SaToggle,
} from '@shared/components';
import { AlertService } from '@shared/services'; // uis(toast)
import { SA_COMPONENT_DEFAULTS } from '@core/component-defaults/component-defaults';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import { UI_COMPONENTS, groupsOf, type UiComponentEntry } from './ui-system.catalog';
import { UiSystem } from './ui-system';

const entryOf = (id: string): UiComponentEntry => {
  const entry = UI_COMPONENTS.find((candidate) => candidate.id === id);
  if (!entry) throw new Error(`El catálogo no tiene "${id}".`);
  return entry;
};
const idsOf = (id: string): string[] => entryOf(id).variants.map((variant) => variant.id);

/** Dibujar estas páginas es lento en un equipo cargado: los 5 s por defecto no bastan. */
const SLOW_RENDER_MS = 20_000;

describe('UiSystem', { timeout: SLOW_RENDER_MS }, () => {
  beforeEach(() => {
    // jsdom no implementa `<dialog>.show()` ni `.close()`: el panel los llama al abrirse y al cerrarse.
    HTMLDialogElement.prototype.show ??= function (this: HTMLDialogElement) {
      this.setAttribute('open', '');
    };
    HTMLDialogElement.prototype.close ??= function (this: HTMLDialogElement) {
      this.removeAttribute('open');
    };
    // jsdom tampoco implementa `Element.scrollTo`, que las pestañas usan para traer la elegida a la vista.
    HTMLElement.prototype.scrollTo ??= function () {};
  });

  const render = async () => {
    // Algunas vistas previas enlazan con otras páginas (los pedidos del panel de contacto): el catálogo vive bajo el router.
    await TestBed.configureTestingModule({ imports: [UiSystem], providers: [provideRouter([])] }).compileComponents();
    const fixture = TestBed.createComponent(UiSystem);
    await fixture.whenStable();
    const root = fixture.nativeElement as HTMLElement;
    const card = (id: string) => root.querySelector(`[data-component="${id}"]`) as HTMLElement;
    const component = fixture.componentInstance;
    /** Pone a la vista la sección de la variante: las tarjetas por secciones solo pintan la elegida. */
    const reveal = async (id: string, variantId: string) => {
      const entry = entryOf(id);
      component.setSection(entry, entry.variants.find((candidate) => candidate.id === variantId)!.group);
      await fixture.whenStable();
    };
    return { fixture, component, root, card, reveal };
  };
  const overlay = () => document.querySelector('.cdk-overlay-container') as HTMLElement;

  it('lista cada componente con su selector y una vista previa', async () => {
    const { root } = await render();
    const cards = root.querySelectorAll('article[data-component]');
    expect(cards).toHaveLength(UI_COMPONENTS.length);
    expect(root.textContent).toContain('sa-button');
    expect(Array.from(cards).every((card) => card.querySelector('.border-dashed') !== null)).toBe(true);
  }, SLOW_RENDER_MS);

  it('dice qué valores cambian un componente', async () => {
    const { card } = await render();
    expect(card('button').textContent).toContain('Tamaño de botones');
    expect(card('toast').textContent).toContain('Tamaño de fuente'); // uis(toast)
    expect(card('avatar').textContent).toContain('ningún token'); // uis(avatar)
  });

  it('filtra el catálogo por lo que se escribe', async () => {
    const { fixture, component, root } = await render();
    component.query.set('sa-button');
    await fixture.whenStable();
    const cards = Array.from(root.querySelectorAll('article[data-component]'));
    expect(cards.map((card) => card.getAttribute('data-component'))).toContain('button');
    expect(cards.length).toBeLessThan(UI_COMPONENTS.length);

    component.query.set('zzz-no-component');
    await fixture.whenStable();
    expect(root.querySelectorAll('article[data-component]')).toHaveLength(0);
    expect(root.textContent).toContain('Ningún componente coincide');
  });

  it('contrae la vista previa de un componente con la animación de acordeón y la vuelve a expandir', async () => {
    const { fixture, component, card } = await render();
    const collapse = () => card('button').querySelector('[data-preview]') as HTMLElement;
    expect(collapse().classList.contains('sa-collapse-grid')).toBe(true);
    expect(collapse().classList.contains('is-collapsed')).toBe(false);

    component.setShown('button', false);
    await fixture.whenStable();
    expect(collapse().classList.contains('is-collapsed')).toBe(true);
    expect(collapse().hasAttribute('inert')).toBe(true);

    component.setShown('button', true);
    await fixture.whenStable();
    expect(collapse().classList.contains('is-collapsed')).toBe(false);
  });

  it('expande y contrae el código de todas las variantes con la misma animación', async () => {
    const { fixture, card } = await render();
    const toggle = card('button').querySelector('[data-all-code-toggle]') as HTMLButtonElement;
    const collapse = () => card('button').querySelector('[data-all-code]') as HTMLElement;
    expect(collapse().classList.contains('is-collapsed')).toBe(true);
    expect(toggle.getAttribute('aria-expanded')).toBe('false');

    toggle.click();
    await fixture.whenStable();
    expect(collapse().classList.contains('is-collapsed')).toBe(false);
    expect(toggle.getAttribute('aria-expanded')).toBe('true');

    toggle.click();
    await fixture.whenStable();
    expect(collapse().classList.contains('is-collapsed')).toBe(true);
  });

  describe('variants', () => {
    it('da a cada componente más de una variante que mirar', () => {
      for (const entry of UI_COMPONENTS.filter((candidate) => !candidate.noPreview)) {
        expect(entry.variants.length, entry.id).toBeGreaterThan(1);
        expect(new Set(entry.variants.map((variant) => variant.id)).size, entry.id).toBe(entry.variants.length);
      }
    });

    it('muestra cada tamaño de botón y cada severidad, cada uno en su sección', async () => {
      const { fixture, component, card } = await render();
      expect(idsOf('button')).toEqual(
        expect.arrayContaining([
          'size-xsmall',
          'size-small',
          'size-medium',
          'size-high',
          'size-large',
          'severity-primary',
          'severity-danger',
          'outlined',
          'text',
          'dashed',
          'raised',
          'icon-only',
          'loading',
          'disabled',
        ]),
      );
      for (const variant of entryOf('button').variants) {
        component.setSection(entryOf('button'), variant.group);
        await fixture.whenStable();
        expect(card('button').querySelector(`[data-variant="${variant.id}"] sa-button`), variant.id).not.toBeNull();
      }
    });

    // uis:begin(input)
    it('muestra los modos y los tipos del campo de texto', async () => {
      const { fixture, component, card } = await render();
      expect(idsOf('input')).toEqual(expect.arrayContaining(['mode-in', 'mode-on', 'mode-over', 'type-text', 'type-number', 'type-tel', 'type-price', 'type-tags', 'required', 'readonly', 'icon-left', 'icon-right']));
      let shown = 0;
      for (const group of groupsOf(entryOf('input'))) {
        component.setSection(entryOf('input'), group.name);
        await fixture.whenStable();
        shown += card('input').querySelectorAll('sa-input').length;
      }
      expect(shown).toBe(entryOf('input').variants.length);
    });
    // uis:end

    it('cubre las opciones del resto de los componentes', () => {
      expect(idsOf('select')).toEqual(expect.arrayContaining(['mode-in', 'mode-on', 'mode-over', 'multiple', 'clearable', 'icon-only'])); // uis(select)
      expect(idsOf('textarea')).toEqual(expect.arrayContaining(['mode-in', 'mode-on', 'mode-over', 'required', 'readonly'])); // uis(textarea)
      expect(idsOf('tabs')).toEqual(expect.arrayContaining(['default', 'pills', 'compact', 'default-icons', 'pills-icons', 'compact-icons', 'fit-icons', 'fit-counts', 'overflow-icons', 'overflow-counts'])); // uis(tabs)
      expect(idsOf('avatar')).toEqual(expect.arrayContaining(['shape-circle', 'shape-rounded', 'size-24', 'size-40', 'size-80'])); // uis(avatar)
      expect(idsOf('icon')).toEqual(expect.arrayContaining(['filled', 'fill-color'])); // uis(icon)
      expect(idsOf('divider')).toEqual(expect.arrayContaining(['horizontal-solid', 'horizontal-dashed', 'horizontal-dotted', 'vertical-solid'])); // uis(divider)
      expect(idsOf('skeleton-region')).toEqual(['reveal', 'text', 'lines', 'box', 'round', 'pill', 'rows']); // uis(skeleton-region)
      expect(idsOf('tooltip')).toEqual(['host-top', 'host-bottom', 'host-left', 'host-right', 'text-top', 'text-bottom', 'text-left', 'text-right', 'host-delay']); // uis(tooltip)
      expect(idsOf('popover')).toEqual(expect.arrayContaining(['top', 'bottom', 'left', 'right', 'actions'])); // uis(popover)
      expect(idsOf('theme-color-picker')).toEqual(expect.arrayContaining(['size-small', 'tooltip-top', 'panel-top', 'panel-bottom', 'panel-left', 'panel-right'])); // uis(theme-color-picker)
      expect(idsOf('toggle')).toEqual(expect.arrayContaining(['off', 'on', 'disabled-off', 'disabled-on'])); // uis(toggle)
      expect(idsOf('checkbox')).toEqual(expect.arrayContaining(['unchecked', 'checked', 'indeterminate', 'disabled'])); // uis(checkbox)
      expect(idsOf('toast')).toEqual(expect.arrayContaining(['success', 'info', 'warning', 'error', 'secondary', 'contrast', 'loading', 'position-top-center'])); // uis(toast)
      expect(UI_COMPONENTS.find((entry) => entry.id === 'table')?.variants.find((variant) => variant.id === 'basic')?.inputs['rows']).toBe(10); // uis(table)
      expect(idsOf('table')).toEqual(expect.arrayContaining(['basic', 'empty', 'loading', 'no-paginator', 'selectable'])); // uis(table)
      expect(idsOf('datepicker')).toEqual(expect.arrayContaining(['mode-on', 'mode-in', 'mode-over', 'min-date', 'manual-time'])); // uis(datepicker)
      expect(idsOf('section-nav')).toEqual(expect.arrayContaining(['basic', 'description', 'summary'])); // uis(section-nav)
      expect(idsOf('selectable-item')).toEqual(expect.arrayContaining(['default', 'selected', 'dimmed'])); // uis(selectable-item)
      expect(idsOf('reorder-list')).toEqual(expect.arrayContaining(['basic', 'handle'])); // uis(reorder-list)
      expect(idsOf('preview')).toEqual(expect.arrayContaining(['empty', 'image', 'disabled', 'hint'])); // uis(preview)
      expect(idsOf('media-preview')).toEqual(expect.arrayContaining(['image', 'file-name'])); // uis(media-preview)
      expect(idsOf('weekly-schedule')).toEqual(expect.arrayContaining(['empty', 'workweek', 'all-day'])); // uis(weekly-schedule)
      expect(idsOf('carousel')).toEqual(expect.arrayContaining(['autoplay', 'manual', 'single', 'viewer', 'narrow', 'framing', 'cards'])); // uis(carousel)
      expect(idsOf('timeline')).toEqual(expect.arrayContaining(['stacked', 'stacked-image', 'alternating'])); // uis(timeline)
      expect(idsOf('site-header')).toEqual(expect.arrayContaining(['pill', 'fixed', 'narrow'])); // uis(site-header)
    });

    it('da vista previa a todos los componentes, ninguno queda solo con su código', () => {
      expect(UI_COMPONENTS.filter((entry) => entry.noPreview).map((entry) => entry.id)).toEqual([]);
    });

    it('dibuja una vista previa para cada variante de cada componente que tiene', async () => {
      const { fixture, component, card } = await render();
      for (const entry of UI_COMPONENTS.filter((candidate) => !candidate.noPreview)) {
        for (const variant of entry.variants) {
          if (entry.bySection) {
            component.setSection(entry, variant.group);
            await fixture.whenStable();
          }
          expect(card(entry.id).querySelector(`[data-variant="${variant.id}"]`), `${entry.id}/${variant.id}`).not.toBeNull();
        }
      }
    }, SLOW_RENDER_MS);
  });

  describe('los componentes sin vista previa todavía', () => {
    it('muestran su selector y cómo se usan, y ninguna vista previa', async () => {
      const { card } = await render();
      for (const entry of UI_COMPONENTS.filter((candidate) => candidate.noPreview)) {
        expect(card(entry.id).textContent, entry.id).toContain(entry.selector);
        expect(card(entry.id).textContent, entry.id).toContain('todavía no tiene vista previa');
        expect(card(entry.id).querySelector('[data-variant]'), entry.id).toBeNull();
        expect(card(entry.id).querySelector('[data-selected-code]')?.textContent, entry.id).toContain(entry.selector);
      }
    });
  });

  describe('las propiedades de los componentes', () => {
    const CLASSES: Record<string, Type<unknown>> = {
      icon: SaIcon, // uis(icon)
      button: SaButton,
      input: SaInput, // uis(input)
      textarea: SaTextarea, // uis(textarea)
      checkbox: SaCheckbox, // uis(checkbox)
      toggle: SaToggle,
      select: SaSelect, // uis(select)
      avatar: SaAvatar, // uis(avatar)
      divider: SaDivider, // uis(divider)
      modal: SaModal, // uis(modal)
      drawer: SaDrawer, // uis(drawer)
      tabs: SaTabs, // uis(tabs)
      popover: SaPopover, // uis(popover)
    };

    it('muestra cada entrada de cada componente, o dice por qué no', () => {
      for (const [id, type] of Object.entries(CLASSES)) {
        const entry = entryOf(id);
        const shown = new Set<string>();
        const note = (props: Record<string, unknown>) => Object.keys(props).forEach((name) => shown.add(name.replace(/^[[(]+|[\])]+$/g, '')));
        for (const variant of entry.variants) note(variant.props);
        note(entry.baseProps ?? {});
        for (const option of entry.options ?? []) if (option.prop) shown.add(option.prop);
        const missing = (reflectComponentType(type)?.inputs ?? []).map((input) => input.propName).filter((name) => !shown.has(name) && !(entry.notShown ?? []).includes(name));
        expect(missing, id).toEqual([]);
      }
    });
  });

  describe('los modos del campo', () => {
    const FIELDS = [
      { id: 'input', tag: 'sa-input', hostClass: 'sa-input' }, // uis(input)
      { id: 'textarea', tag: 'sa-textarea', hostClass: 'sa-textarea' }, // uis(textarea)
      { id: 'select', tag: 'sa-select', hostClass: 'sa-select' }, // uis(select)
    ];

    it('son una sección propia, la primera de la tarjeta, y ninguna tarjeta tiene un selector del modo', async () => {
      const { root } = await render();
      expect(root.querySelector('[data-mode-chip]')).toBeNull();
      for (const { id } of FIELDS) {
        expect('modes' in entryOf(id), id).toBe(false);
        expect(groupsOf(entryOf(id))[0].name, id).toBe('Modos');
        expect(
          idsOf(id).filter((variantId) => /-(on|in|over)$/.test(variantId)),
          id,
        ).toEqual(['mode-on', 'mode-in', 'mode-over']);
      }
    });

    it('muestran los tres modos lado a lado en esa sección, cada uno en la suya', async () => {
      const { card } = await render();
      for (const { id, tag, hostClass } of FIELDS) {
        // Cada campo marca el modo `over` con una clase de su caja; `on` e `in` solo se distinguen por dónde va la etiqueta.
        const isOver = (variantId: string) => card(id).querySelector(`[data-variant="${variantId}"] ${tag} [class*="${hostClass}-over"]`) !== null;
        expect(isOver('mode-on'), `${id} on`).toBe(false);
        expect(isOver('mode-in'), `${id} in`).toBe(false);
        expect(isOver('mode-over'), `${id} over`).toBe(true);
      }
    });

    // uis:begin(input)
    it('deja mostrar y ocultar la contraseña con el ojo', async () => {
      const { fixture, component, card, reveal } = await render();
      const input = entryOf('input');
      await reveal('input', 'type-password');
      const figure = () => card('input').querySelector('[data-variant="type-password"]') as HTMLElement;
      expect(figure().querySelector('input')?.getAttribute('type')).toBe('password');
      expect(figure().querySelector('svg.lucide-eye')).not.toBeNull();

      (figure().querySelector('svg.lucide-eye')?.closest('sa-icon') as HTMLElement).click();
      await fixture.whenStable();
      expect(figure().querySelector('input')?.getAttribute('type')).toBe('text');
      expect(figure().querySelector('svg.lucide-eye-off')).not.toBeNull();

      component.choose(input, input.variants.find((variant) => variant.id === 'type-password')!);
      expect(component.codeOf(input)).toContain('iconClickable');
    });
    // uis:end
  });

  // uis:begin(tabs)
  describe('tabs', () => {
    it('muestra cada tamaño junto a otro en la sección de tamaños, para ver la diferencia', () => {
      const sizes = entryOf('tabs').variants.filter((variant) => variant.group === 'Tamaños');
      const compact = sizes.filter((variant) => variant.props['size'] === 'compact');
      const normal = sizes.filter((variant) => variant.props['size'] === 'default');
      expect(compact.length).toBe(4);
      expect(normal.length).toBe(compact.length);
      for (const variant of compact) {
        const twin = normal.find((candidate) => candidate.props['variant'] === variant.props['variant'] && candidate.props['[tabs]'] === variant.props['[tabs]']);
        expect(twin, variant.id).toBeDefined();
      }
    });

    it('mantiene independiente cada ejemplo: elegir una pestaña en uno no cambia los demás', async () => {
      const { reveal, card } = await render();
      const active = (id: string) => card('tabs').querySelector(`[data-variant="${id}"] .sa-tab--active`)?.textContent?.trim();
      const second = (id: string) => card('tabs').querySelectorAll(`[data-variant="${id}"] .sa-tab`)[1] as HTMLElement;
      const activeOf = async (id: string) => {
        await reveal('tabs', id);
        return active(id);
      };

      await reveal('tabs', 'pills');
      second('pills').click();
      expect(await activeOf('pills')).toContain('Dos');
      for (const id of ['default', 'default-icons', 'compact', 'pills-compact', 'compact-icons', 'overflow-icons', 'fit-icons']) {
        expect(await activeOf(id), id).not.toContain('Dos');
      }

      await reveal('tabs', 'compact');
      second('compact').click();
      expect(await activeOf('compact')).toContain('Dos');
      expect(await activeOf('default')).not.toContain('Dos');
      expect(await activeOf('pills')).toContain('Dos');
    });

    it('no tiene estado compartido entre variantes', () => {
      expect('sharedGroups' in entryOf('tabs')).toBe(false);
    });
  });
  // uis:end

  // uis:begin(tooltip)
  describe('el globo de ayuda', () => {
    it('se muestra sobre todo el botón y sobre su texto, en cada posición', async () => {
      const { card, reveal } = await render();
      for (const position of ['top', 'bottom', 'left', 'right']) {
        await reveal('tooltip', `host-${position}`);
        const host = card('tooltip').querySelector(`[data-variant="host-${position}"]`) as HTMLElement;
        expect(host.querySelector('sa-button')?.hasAttribute('satooltip'), position).toBe(true);
        expect(host.querySelector('[data-chip]')?.textContent).toContain('host');
        await reveal('tooltip', `text-${position}`);
        const text = card('tooltip').querySelector(`[data-variant="text-${position}"]`) as HTMLElement;
        expect(text.querySelector('sa-button span[satooltip]'), position).not.toBeNull();
        expect(text.querySelector('[data-chip]')?.textContent).toContain('texto');
      }
    });
  });
  // uis:end

  describe('las etiquetas', () => {
    it('pintan los nombres de variante y los valores con la superficie oscura de los campos, en ambos temas', async () => {
      const { root } = await render();
      const chips = Array.from(root.querySelectorAll('[data-chip], [data-token]'));
      expect(chips.length).toBeGreaterThan(50);
      for (const chip of chips) {
        expect(chip.className).toContain('bg-(--app-control-surface-bg)');
        expect(chip.className).not.toContain('badge-soft-bg');
      }
    });

    it('marcan la variante elegida con el color primario, no con un fondo más claro', async () => {
      const { card } = await render();
      const chosen = card('button').querySelector('[data-chip][aria-pressed="true"]') as HTMLElement;
      expect(chosen.className).toContain('text-(--app-badge-soft-text)');
      expect(chosen.className).toContain('border-(--app-badge-soft-text)');
    });
  });

  // uis:begin(select)
  describe('el select de solo lectura', () => {
    it('muestra un valor elegido para poder juzgar el aspecto de solo lectura', async () => {
      const { card, reveal } = await render();
      await reveal('select', 'readonly');
      const field = () => card('select').querySelector('[data-variant="readonly"] input') as HTMLInputElement;
      expect(field().value).toBe('Pro');
      expect(card('select').querySelector('[data-variant="readonly"] sa-select')).not.toBeNull();
    });
  });
  // uis:end

  // uis:begin(skeleton-region)
  describe('el esqueleto', () => {
    it('pasa de cargando a listo sobre la misma vista', async () => {
      const { fixture, card } = await render();
      const region = () => card('skeleton-region').querySelector('[data-variant="reveal"] .sa-skr') as HTMLElement;
      expect(region().classList).toContain('sa-skr-loading');
      expect(region().textContent).toContain('Ana López');
      (Array.from(card('skeleton-region').querySelectorAll('button')).find((button) => button.textContent?.includes('Mostrar los datos')) as HTMLButtonElement).click();
      await fixture.whenStable();
      expect(region().classList).not.toContain('sa-skr-loading');
    });

    it('dibuja las filas con las pistas, sin datos inventados', async () => {
      const { card, reveal } = await render();
      await reveal('skeleton-region', 'rows');
      const rows = card('skeleton-region').querySelectorAll('[data-variant="rows"] [data-sk-row]');
      expect(rows).toHaveLength(3);
      expect(rows[0]!.textContent).not.toMatch(/[a-z]/i);
    });
  });
  // uis:end

  describe('las tarjetas mostradas por sección', () => {
    it('no muestra ningún valor por defecto de la aplicación que elegir, en ninguna tarjeta', async () => {
      const { root } = await render();
      expect(root.querySelector('[data-defaults], [data-default], [data-default-chip]')).toBeNull();
      expect(root.textContent).not.toContain('Por defecto en la aplicación');
    });

    it('son todas las tarjetas que tienen vista previa, incluso la de un solo grupo, y ninguna otra', () => {
      for (const entry of UI_COMPONENTS) {
        expect(entry.bySection === true, entry.id).toBe(!entry.noPreview);
      }
    });

    it('conserva el ancho de la tarjeta sea cual sea el código: la vista previa y el código tienen una columna que se puede encoger', async () => {
      const { card } = await render();
      for (const entry of UI_COMPONENTS) {
        expect(card(entry.id).querySelector('[data-preview]')?.className, entry.id).toContain('grid-cols-[minmax(0,1fr)]');
        expect(card(entry.id).querySelector('[data-all-code]')?.className, entry.id).toContain('grid-cols-[minmax(0,1fr)]');
      }
    });

    it('da una caja más alta a las tarjetas cuyas secciones son más altas, y la misma al resto', async () => {
      const { card } = await render();
      expect(UI_COMPONENTS.filter((entry) => entry.boxMinHeight).length).toBeGreaterThan(0);
      for (const entry of UI_COMPONENTS.filter((candidate) => candidate.bySection)) {
        const box = card(entry.id).querySelector('[data-preview] .border-dashed') as HTMLElement;
        expect(box.className, entry.id).toContain(entry.boxMinHeight ?? 'min-h-48');
      }
    });

    it('no dibuja en las tarjetas una separación con eje propio: es gap-N y nada más', async () => {
      const { root } = await render();
      const own = (element: Element) => {
        for (let parent = element.parentElement; parent && parent !== root; parent = parent.parentElement) if (parent.tagName.includes('-')) return false;
        return true;
      };
      const withAxis = Array.from(root.querySelectorAll('[class*="gap-x-"], [class*="gap-y-"]')).filter(own);
      expect(withAxis.map((element) => element.className)).toEqual([]);
    });

    it('da a las vistas previas de la tarjeta los valores del proyecto sin los del componente', async () => {
      const { fixture, component, card } = await render();
      TestBed.inject(DesignPreferencesService).set('componentDefaults', { button: { size: 'small', severity: 'danger', variant: 'dashed' } });
      await fixture.whenStable();
      expect(component.defaultsInjectorOf(entryOf('button'))?.get(SA_COMPONENT_DEFAULTS)()).toEqual({});
      const button = (variantId: string) => card('button').querySelector(`[data-variant="${variantId}"] button`) as HTMLButtonElement;
      for (const [section, id] of [
        ['Tamaños', 'size-small'],
        ['Variantes', 'raised'],
        ['Iconos', 'badge'],
        ['Estados', 'loading'],
      ]) {
        component.setSection(entryOf('button'), section);
        await fixture.whenStable();
        expect(button(id).className, id).not.toMatch(/sa-btn-(danger|dashed)\b/);
      }
      expect(button('loading').className).toContain('sa-btn-medium');
    });

    it('deja en paz los valores del proyecto cuando se elige o se toca una variante en la vista previa', async () => {
      const { fixture, card } = await render();
      const service = TestBed.inject(DesignPreferencesService);
      (card('button').querySelector('[data-variant="size-large"] [data-chip]') as HTMLButtonElement).click();
      (card('button').querySelector('[data-variant="size-small"] button') as HTMLButtonElement).click();
      await fixture.whenStable();
      expect(service.preferences().componentDefaults).toEqual({});
      expect(service.hasChanges()).toBe(false);
    });

    const sections = (card: HTMLElement) => Array.from(card.querySelectorAll('[data-section-chip]')) as HTMLButtonElement[];
    const shown = (card: HTMLElement) => Array.from(card.querySelectorAll('[data-preview] section[data-group]')).map((section) => section.getAttribute('aria-label'));

    it('ofrece cada grupo de la tarjeta como sección, la primera elegida, y ninguna otra tarjeta las tiene', async () => {
      const { card } = await render();
      for (const entry of UI_COMPONENTS.filter((candidate) => !candidate.noPreview)) {
        const names = groupsOf(entry).map((group) => group.name);
        if (entry.bySection) {
          expect(sections(card(entry.id)).map((chip) => chip.textContent?.trim()), entry.id).toEqual(names);
          expect(sections(card(entry.id)).map((chip) => chip.getAttribute('aria-pressed')), entry.id).toEqual(['true', ...names.slice(1).map(() => 'false')]);
          expect(shown(card(entry.id)), entry.id).toEqual([names[0]]);
        } else {
          expect(sections(card(entry.id)), entry.id).toHaveLength(0);
          expect(shown(card(entry.id)), entry.id).toEqual(names);
        }
      }
      expect(sections(card('button'))).toHaveLength(9);
    });

    it('muestra solo las vistas previas de la sección elegida, y escribe en el código su primera variante', async () => {
      const { fixture, card } = await render();
      expect(card('button').querySelector('[data-variant="size-xsmall"]')).not.toBeNull();
      expect(card('button').querySelector('[data-variant="severity-primary"]')).toBeNull();
      sections(card('button'))[1].click();
      await fixture.whenStable();
      expect(shown(card('button'))).toEqual(['Severidades']);
      expect(card('button').querySelector('[data-variant="severity-primary"]')).not.toBeNull();
      expect(card('button').querySelector('[data-variant="size-xsmall"]')).toBeNull();
      expect(sections(card('button')).map((chip) => chip.getAttribute('aria-pressed'))).toEqual(['false', 'true', ...Array(7).fill('false')]);
      expect(card('button').querySelector('[data-selected-code]')?.textContent).toContain('severity="primary"');
    });

    it('mantiene la caja de la vista previa a la misma altura en cada sección, con las variantes centradas y un gap-N entre ellas', async () => {
      const { fixture, card } = await render();
      for (const index of [0, 5, 8]) {
        sections(card('button'))[index].click();
        await fixture.whenStable();
        const box = card('button').querySelector('[data-preview] .border-dashed') as HTMLElement;
        const row = box.querySelector('section > div')?.className;
        expect(box.className, String(index)).toContain('min-h-48');
        expect(box.className, String(index)).toContain('justify-center');
        expect(row, String(index)).toContain('justify-center');
        expect(row, String(index)).toContain('gap-8');
        expect(row, String(index)).not.toMatch(/gap-[xy]-/);
      }
    });

    // uis:begin(icon)
    it('es igual en el icono: sus grupos son secciones, una cada vez', async () => {
      const { fixture, card } = await render();
      expect(shown(card('icon'))).toEqual(['Tamaños']);
      sections(card('icon'))[1].click();
      await fixture.whenStable();
      expect(shown(card('icon'))).toEqual(['Colores']);
      expect(card('icon').querySelector('[data-selected-code]')?.textContent).toContain('color=');
    });
    // uis:end
  });

  describe('code', () => {
    it('sigue la variante elegida', async () => {
      const { fixture, component, card } = await render();
      const button = entryOf('button');
      const code = () => (card('button').querySelector('[data-selected-code]') as HTMLElement).textContent ?? '';

      expect(component.selectedOf(button).id).toBe(button.variants[0].id);

      component.choose(button, button.variants.find((variant) => variant.id === 'size-xsmall')!);
      await fixture.whenStable();
      expect(code()).toContain('size="xsmall"');

      component.choose(button, button.variants.find((variant) => variant.id === 'size-large')!);
      await fixture.whenStable();
      expect(code()).toContain('size="large"');
      expect(code()).not.toContain('xsmall');
    });

    // uis:begin(avatar)
    it('se elige pulsando la etiqueta de una variante', async () => {
      const { fixture, card } = await render();
      (card('avatar').querySelector('[data-variant="shape-rounded"] [data-chip]') as HTMLButtonElement).click();
      await fixture.whenStable();
      expect(card('avatar').querySelector('[data-selected-code]')?.textContent).toContain('shape="rounded"');
      expect(card('avatar').querySelector('[data-variant="shape-rounded"] [data-chip]')?.getAttribute('aria-pressed')).toBe('true');
    });
    // uis:end

    // uis:begin(tooltip)
    it('lista el código de cada variante de un componente', async () => {
      const { component } = await render();
      const all = component.allCodeOf(entryOf('tooltip'));
      for (const position of ['top', 'bottom', 'left', 'right']) {
        expect(all).toContain(`tooltipPosition="${position}"`);
      }
    });
    // uis:end

    // uis:begin(toast)
    it('muestra el aviso con el método del tipo elegido', async () => {
      const { component } = await render();
      const toast = entryOf('toast');
      component.choose(toast, toast.variants.find((variant) => variant.id === 'error')!);
      expect(component.codeOf(toast)).toContain('showError(');
    });
    // uis:end
  });

  // uis:begin(drawer|modal)
  describe('overlays', () => {
    // uis:begin(drawer)
    it('abre el panel lateral sobre toda la página, en cada posición', async () => {
      const { fixture, component } = await render();
      const drawer = entryOf('drawer');
      expect(idsOf('drawer')).toEqual(expect.arrayContaining(['left', 'right', 'top', 'bottom', 'full']));

      for (const position of ['left', 'right', 'top', 'bottom', 'full']) {
        component.openOverlay(drawer, drawer.variants.find((variant) => variant.id === position)!);
        await fixture.whenStable();
        const panel = overlay().querySelector('dialog.sa-drawer') as HTMLElement | null;
        expect(panel, position).not.toBeNull();
        expect(panel?.classList.contains(`sa-drawer-${position}`), position).toBe(true);
        expect((fixture.nativeElement as HTMLElement).contains(panel), position).toBe(false);
        component.drawerOpen.set(false);
        await fixture.whenStable();
      }
    });
    // uis:end

    // uis:begin(drawer)
    it('muestra el panel lateral con su cabecera, su contenido y su pie', async () => {
      const { fixture, component } = await render();
      const drawer = entryOf('drawer');
      component.setOption(drawer, drawer.options!.find((option) => option.id === 'footer')!, true);
      component.openOverlay(drawer, drawer.variants[0]);
      await fixture.whenStable();

      const panel = overlay().querySelector('dialog.sa-drawer') as HTMLElement;
      expect(Array.from(panel.children).map((child) => child.className)).toEqual(['sa-drawer-header', 'sa-drawer-content', 'sa-drawer-footer']);
      expect(panel.querySelector('.sa-drawer-header [drawer-header]')).not.toBeNull();
      expect(panel.querySelector('.sa-drawer-footer [drawer-footer]')).not.toBeNull();
      expect(panel.querySelector('.sa-drawer-close-button')).not.toBeNull();
      expect(panel.classList.contains('sa-drawer--flush')).toBe(true);
      expect(component.codeOf(drawer)).toContain('flush');
      expect(component.codeOf(drawer)).toContain('class="p-5"');
    });
    // uis:end

    // uis:begin(drawer)
    it('aplica las opciones al panel lateral y a su código', async () => {
      const { fixture, component } = await render();
      const drawer = entryOf('drawer');
      const closable = drawer.options!.find((option) => option.id === 'closable')!;
      component.openOverlay(drawer, drawer.variants[0]);
      await fixture.whenStable();
      expect(overlay().querySelector('.sa-drawer-close-button')).not.toBeNull();

      component.setOption(drawer, closable, false);
      await fixture.whenStable();
      expect(overlay().querySelector('.sa-drawer-close-button')).toBeNull();
      expect(component.codeOf(drawer)).toContain('[closable]="false"');
    });
    // uis:end

    // uis:begin(modal)
    it('abre el modal sobre la página con su título, su pie y sus opciones', async () => {
      const { fixture, component } = await render();
      const modal = entryOf('modal');
      component.setOption(modal, modal.options!.find((option) => option.id === 'footer')!, true);
      component.openOverlay(modal, modal.variants[0]);
      await fixture.whenStable();

      const panel = overlay().querySelector('.sa-modal') as HTMLElement;
      expect(panel).not.toBeNull();
      expect((fixture.nativeElement as HTMLElement).contains(panel)).toBe(false);
      expect(panel.querySelector('.sa-modal-header-title')?.textContent).toContain('Título');
      expect(panel.querySelector('.sa-modal-footer')).not.toBeNull();
      expect(component.codeOf(modal)).toContain('showFooter');
      expect(panel.classList.contains('sa-modal--flush')).toBe(true);
      expect(component.codeOf(modal)).toContain('flush');
      expect(component.codeOf(modal)).toContain('class="p-5"');
    });
    // uis:end
    // uis:begin(modal)
    it('deja fijar el modal con el interruptor de arrastre, y lo escribe en el código', async () => {
      const { fixture, component } = await render();
      const modal = entryOf('modal');
      const press = (header: HTMLElement) => header.dispatchEvent(new MouseEvent('mousedown', { bubbles: true, clientX: 10, clientY: 10 }));

      const close = modal.variants.find((variant) => variant.id === 'variant-default')!;
      component.openOverlay(modal, close);
      await fixture.whenStable();
      expect(component.codeOf(modal)).not.toContain('draggable');
      press(overlay().querySelector('.sa-modal-header') as HTMLElement);
      expect((overlay().querySelector('.sa-modal') as HTMLElement).style.position).toBe('fixed');
      document.dispatchEvent(new MouseEvent('mouseup'));

      component.modalOpen.set(false);
      await new Promise((resolve) => setTimeout(resolve, 400));
      component.setOption(modal, modal.options!.find((option) => option.id === 'draggable')!, false);
      component.openOverlay(modal, close);
      await fixture.whenStable();

      expect(component.codeOf(modal)).toContain('[draggable]="false"');
      press(overlay().querySelector('.sa-modal-header') as HTMLElement);
      expect((overlay().querySelector('.sa-modal') as HTMLElement).style.position).toBe('');
    });
    // uis:end
  });
  // uis:end

  // uis:begin(drawer|modal)
  describe('las opciones de los paneles superpuestos', () => {
    const toggles = (card: HTMLElement) => Array.from(card.querySelectorAll('[data-preview] label')).map((label) => label.textContent?.trim());
    const sectionChip = (card: HTMLElement, name: string) => Array.from(card.querySelectorAll('[data-section-chip]')).find((chip) => chip.textContent?.trim() === name) as HTMLButtonElement;

    it('pertenecen cada una a una sección: cada opción nombra la sección en la que se muestra', () => {
      for (const id of ['modal', 'drawer']) {
        const entry = entryOf(id);
        const names = groupsOf(entry).map((group) => group.name);
        for (const option of entry.options ?? []) expect(names, `${id}/${option.id}`).toContain(option.section);
      }
    });

    // uis:begin(modal)
    it('muestran en cada sección del modal solo los interruptores que cambian lo que se ve ahí', async () => {
      const { fixture, card } = await render();
      const modal = entryOf('modal');
      expect(groupsOf(modal).map((group) => group.name)).toEqual(['Tamaño', 'Variante']);
      sectionChip(card('modal'), 'Tamaño').click();
      await fixture.whenStable();
      expect(toggles(card('modal'))).toEqual(['Con pie', 'Contenido largo']);

      sectionChip(card('modal'), 'Variante').click();
      await fixture.whenStable();
      expect(toggles(card('modal'))).toEqual(['Botón de cerrar', 'Cierra al hacer clic fuera', 'Se puede mover', 'Se puede redimensionar', 'Icono en el título', 'Punto de color en el título']);
    });

    it('ocultan los interruptores del título cuando se elige la variante sin título', async () => {
      const { fixture, card } = await render();
      sectionChip(card('modal'), 'Variante').click();
      await fixture.whenStable();
      (card('modal').querySelector('[data-variant="preview"] [data-chip]') as HTMLButtonElement).click();
      await fixture.whenStable();
      expect(toggles(card('modal'))).toEqual(['Botón de cerrar', 'Cierra al hacer clic fuera', 'Se puede mover', 'Se puede redimensionar']);
      (card('modal').querySelector('[data-variant="variant-default"] [data-chip]') as HTMLButtonElement).click();
      await fixture.whenStable();
      expect(toggles(card('modal'))).toContain('Icono en el título');
    });

    it('muestra las dos variantes del modal, con título y sin él, y no tiene sección de cierre', () => {
      const modal = entryOf('modal');
      const variants = modal.variants.filter((variant) => variant.group === 'Variante');
      expect(variants.map((variant) => variant.props['variant'])).toEqual(['default', 'preview']);
      expect(modal.variants.some((variant) => variant.group === 'Cierre')).toBe(false);
    });

    it('deja fuera del modal que se abre lo que puso un interruptor de otra sección', async () => {
      const { fixture, component } = await render();
      const modal = entryOf('modal');
      component.setOption(modal, modal.options!.find((option) => option.id === 'footer')!, true);
      component.openOverlay(modal, modal.variants.find((variant) => variant.id === 'preview')!);
      await fixture.whenStable();
      expect(overlay().querySelector('.sa-modal .sa-modal-footer')).toBeNull();
      expect(component.codeOf(modal)).not.toContain('showFooter');

      component.modalOpen.set(false);
      await new Promise((resolve) => setTimeout(resolve, 400));
      component.openOverlay(modal, modal.variants[0]);
      await fixture.whenStable();
      expect(overlay().querySelector('.sa-modal .sa-modal-footer')).not.toBeNull();
    });
    // uis:end

    // uis:begin(drawer)
    it('muestran en cada sección del panel lateral solo los interruptores que cambian lo que se ve ahí', async () => {
      const { fixture, card } = await render();
      const drawer = entryOf('drawer');
      expect(groupsOf(drawer).map((group) => group.name)).toEqual(['Posición', 'Ancho']);
      expect(drawer.variants.some((variant) => variant.group === 'Cierre')).toBe(false);
      expect(toggles(card('drawer'))).toEqual(['Con pie', 'Botón de cerrar', 'Cierra al hacer clic fuera', 'Cierra con Escape', 'Icono de cierre propio', 'Nombre del cierre propio']);
      sectionChip(card('drawer'), 'Ancho').click();
      await fixture.whenStable();
      expect(toggles(card('drawer'))).toEqual(['Contenido largo', 'Densidad compacta']);
    });
    // uis:end
  });
  // uis:end

  // uis:begin(drawer|modal)
  describe('tamaños de los paneles superpuestos', () => {
    // uis:begin(modal)
    it('da al modal el ancho y la forma de la variante elegida', async () => {
      const { fixture, component } = await render();
      const modal = entryOf('modal');
      component.openOverlay(modal, modal.variants.find((variant) => variant.id === 'width-48')!);
      await fixture.whenStable();
      expect((overlay().querySelector('.sa-modal') as HTMLElement).style.width).toBe('48rem');

      component.openOverlay(modal, modal.variants.find((variant) => variant.id === 'preview')!);
      await fixture.whenStable();
      expect(overlay().querySelector('.sa-modal')?.classList.contains('sa-modal--preview')).toBe(true);
    });
    // uis:end

    // uis:begin(drawer)
    it('da al panel lateral el ancho de la variante elegida', async () => {
      const { fixture, component } = await render();
      const drawer = entryOf('drawer');
      component.openOverlay(drawer, drawer.variants.find((variant) => variant.id === 'width-45')!);
      await fixture.whenStable();
      expect((overlay().querySelector('dialog.sa-drawer') as HTMLElement).style.getPropertyValue('--sa-drawer-width')).toBe('45rem');
    });
    // uis:end
  });
  // uis:end

  // uis:begin(toast)
  describe('toast', () => {
    it('muestra un aviso del tipo elegido con el servicio de alertas', async () => {
      const { component } = await render();
      const alerts = TestBed.inject(AlertService);
      const toast = entryOf('toast');
      const success = vi.spyOn(alerts, 'showSuccess');
      const warning = vi.spyOn(alerts, 'showWarning');
      const error = vi.spyOn(alerts, 'showError');
      component.showToast(toast.variants.find((variant) => variant.id === 'success')!);
      component.showToast(toast.variants.find((variant) => variant.id === 'warning')!);
      component.showToast(toast.variants.find((variant) => variant.id === 'error')!);
      expect(success).toHaveBeenCalledOnce();
      expect(warning).toHaveBeenCalledOnce();
      expect(error).toHaveBeenCalledOnce();
    });

    it('pasa la posición de la variante al servicio de alertas en cada tipo', async () => {
      const { component } = await render();
      const alerts = TestBed.inject(AlertService);
      const warning = vi.spyOn(alerts, 'showWarning');
      const error = vi.spyOn(alerts, 'showError');
      const toast = entryOf('toast');
      const withPosition = (method: string) => ({ ...toast.variants[0], props: { method, title: 'T', message: 'M', position: 'bottom-right' } });
      component.showToast(withPosition('showWarning'));
      component.showToast(withPosition('showError'));
      expect(warning).toHaveBeenCalledWith('T', 'M', undefined, undefined, false, 'bottom-right');
      expect(error).toHaveBeenCalledWith('T', 'M', undefined, undefined, 'bottom-right');
    });
  });
  // uis:end

  // uis:begin(search)
  describe('la búsqueda contraída', () => {
    const collapsed = () => entryOf('search').variants.find((variant) => variant.id === 'mode-collapsed')!;
    const frames = async (fixture: { detectChanges: () => void }) => {
      for (let i = 0; i < 3; i++) await new Promise<void>((resolve) => requestAnimationFrame(() => resolve()));
      fixture.detectChanges();
    };
    const collapsedSearch = (root: HTMLElement) => root.querySelector('[data-component="search"] sa-search.sa-search--collapsed') as HTMLElement | null;

    afterEach(() => document.body.replaceChildren());

    it('empieza como un botón solo, como la barra lateral cuando está contraída', async () => {
      const { component, root } = await render();
      expect(component.searchModeOf(collapsed())).toBe('collapsed');
      expect(collapsedSearch(root)?.querySelector('input')).toBeNull();
    });

    it('abre su campo, con el cursor dentro, al pulsar el botón', async () => {
      const { fixture, component, root } = await render();
      document.body.append(root);
      const host = collapsedSearch(root)!;
      (host.querySelector('button') as HTMLButtonElement).click();
      fixture.detectChanges();
      await frames(fixture);

      expect(component.searchModeOf(collapsed())).toBe('input');
      const field = host.querySelector('input');
      expect(field).not.toBeNull();
      expect(document.activeElement).toBe(field);
    });

    it('se vuelve a contraer con Escape y olvida lo escrito', async () => {
      const { component } = await render();
      component.expandSearch(collapsed());
      component.collapsibleSearchControl.setValue('inbox');

      component.collapseSearch(collapsed(), true);

      expect(component.searchModeOf(collapsed())).toBe('collapsed');
      expect(component.collapsibleSearchControl.value).toBe('');
    });

    it('se contrae cuando el campo pierde el foco vacío, y sigue abierto mientras hay texto', async () => {
      const { component } = await render();
      component.expandSearch(collapsed());
      component.collapsibleSearchControl.setValue('inbox');
      component.collapseSearch(collapsed());
      expect(component.searchModeOf(collapsed())).toBe('input');

      component.collapsibleSearchControl.setValue('');
      component.collapseSearch(collapsed());
      expect(component.searchModeOf(collapsed())).toBe('collapsed');
    });

    it('deja los demás modos como están: solo el contraído se abre y se cierra', async () => {
      const { component } = await render();
      const chat = entryOf('search').variants.find((variant) => variant.id === 'mode-chat')!;
      component.expandSearch(chat);
      expect(component.searchModeOf(chat)).toBe('chat');
    });
  });
  // uis:end
});
