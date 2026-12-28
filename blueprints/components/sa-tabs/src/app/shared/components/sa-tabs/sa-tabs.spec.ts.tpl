import { ComponentFixture, TestBed } from '@angular/core/testing';

import { ComponentDefaultsService } from '@core/component-defaults/component-defaults';
import { SaTabs, type SaTab } from './sa-tabs';

const TABS: readonly SaTab[] = [
  { id: 'info', label: 'Información' },
  { id: 'prefs', label: 'Preferencias', icon: 'Settings' },
  { id: 'activity', label: 'Actividad' },
];

type SaTabsInternals = {
  selectTab: (tab: SaTab, event: Event) => void;
  scrollTabIntoView: (tab: HTMLElement) => void;
  syncActiveBar: (tab?: HTMLElement | null) => void;
};

function defineLayout(
  el: HTMLElement,
  props: Partial<Record<'offsetLeft' | 'offsetWidth' | 'clientWidth' | 'scrollWidth', number>>,
): void {
  for (const [key, value] of Object.entries(props)) {
    Object.defineProperty(el, key, { value, configurable: true });
  }
}

describe('SaTabs', () => {
  let fixture: ComponentFixture<SaTabs>;
  let component: SaTabs;
  let internals: SaTabsInternals;

  beforeEach(async () => {
    TestBed.overrideComponent(SaTabs, {
      set: {
        imports: [],
        template: '',
      },
    });

    await TestBed.configureTestingModule({
      imports: [SaTabs],
    }).compileComponents();

    fixture = TestBed.createComponent(SaTabs);
    component = fixture.componentInstance;
    internals = component as unknown as SaTabsInternals;
    fixture.componentRef.setInput('tabs', TABS);
    component.active.set('info');
    fixture.detectChanges();
  });

  it('crea el componente', () => {
    expect(component).toBeTruthy();
  });

  it('actualiza la pestaña activa al elegir otra opción', () => {
    component.active.set('activity');

    expect(component.active()).toBe('activity');
  });

  it('conserva la pestaña activa al elegir la actual', () => {
    component.active.set('info');

    expect(component.active()).toBe('info');
  });

  describe('scrollTabIntoView', () => {
    function buildContent(): HTMLElement {
      const content = document.createElement('div');
      content.className = 'sa-tablist-content';
      content.scrollTo = vi.fn();
      defineLayout(content, { clientWidth: 200 });
      fixture.nativeElement.appendChild(content);
      return content;
    }

    it('sin carril de tabs (.sa-tablist-content ausente) no hace nada', () => {
      const tab = document.createElement('div');
      expect(() => internals.scrollTabIntoView(tab)).not.toThrow();
    });

    it('desplaza hacia la izquierda cuando el tab queda antes del área visible', () => {
      const content = buildContent();
      content.scrollLeft = 100;
      const tab = document.createElement('div');
      defineLayout(tab, { offsetLeft: 10, offsetWidth: 50 });

      internals.scrollTabIntoView(tab);

      expect(content.scrollTo).toHaveBeenCalledWith({ left: 0, behavior: 'smooth' });
    });

    it('desplaza hacia la derecha cuando el tab queda después del área visible', () => {
      const content = buildContent();
      content.scrollLeft = 0;
      const tab = document.createElement('div');
      defineLayout(tab, { offsetLeft: 300, offsetWidth: 50 });

      internals.scrollTabIntoView(tab);

      expect(content.scrollTo).toHaveBeenCalledWith({
        left: 300 + 50 + 52 - 200,
        behavior: 'smooth',
      });
    });

    it('no desplaza cuando el tab ya está visible', () => {
      const content = buildContent();
      content.scrollLeft = 0;
      const tab = document.createElement('div');
      defineLayout(tab, { offsetLeft: 60, offsetWidth: 40 });

      internals.scrollTabIntoView(tab);

      expect(content.scrollTo).not.toHaveBeenCalled();
    });
  });

  describe('syncActiveBar', () => {
    function buildBar(): HTMLElement {
      const bar = document.createElement('div');
      bar.className = 'sa-tablist-active-bar';
      fixture.nativeElement.appendChild(bar);
      return bar;
    }

    it('sin barra activa (.sa-tablist-active-bar ausente) no hace nada', () => {
      const tab = document.createElement('div');
      expect(() => internals.syncActiveBar(tab)).not.toThrow();
    });

    it('ajusta el ancho y la posición de la barra al tab recibido', () => {
      const bar = buildBar();
      const tab = document.createElement('div');
      defineLayout(tab, { offsetLeft: 24, offsetWidth: 80 });

      internals.syncActiveBar(tab);

      expect(bar.style.width).toBe('80px');
      expect(bar.style.left).toBe('24px');
    });

    it('sin tab explícito, usa .sa-tab--active como referencia', () => {
      const bar = buildBar();
      const active = document.createElement('div');
      active.className = 'sa-tab--active';
      defineLayout(active, { offsetLeft: 5, offsetWidth: 30 });
      fixture.nativeElement.appendChild(active);

      internals.syncActiveBar();

      expect(bar.style.width).toBe('30px');
      expect(bar.style.left).toBe('5px');
    });

    it('en variant pills, toma el color del tab desde --sa-tab-color', () => {
      fixture.componentRef.setInput('variant', 'pills');
      const bar = buildBar();
      const tab = document.createElement('div');
      defineLayout(tab, { offsetLeft: 0, offsetWidth: 10 });
      tab.style.setProperty('--sa-tab-color', '#ff0000');

      internals.syncActiveBar(tab);

      expect(bar.style.background).toBe('rgb(255, 0, 0)');
    });
  });

  describe('selectTab', () => {
    it('actualiza el tab activo aunque no haya currentTarget', () => {
      expect(() =>
        internals.selectTab(TABS[2], { currentTarget: null } as unknown as Event),
      ).not.toThrow();
      expect(component.active()).toBe('activity');
    });

    it('llama a scrollTabIntoView y syncActiveBar con el tab clickeado', () => {
      const scrollSpy = vi.spyOn(internals, 'scrollTabIntoView');
      const syncSpy = vi.spyOn(internals, 'syncActiveBar');
      const tab = document.createElement('div');

      internals.selectTab(TABS[1], { currentTarget: tab } as unknown as Event);

      expect(component.active()).toBe('prefs');
      expect(scrollSpy).toHaveBeenCalledWith(tab);
      expect(syncSpy).toHaveBeenCalledWith(tab);
    });
  });
});

describe('SaTabs · contador (template real)', () => {
  let fixture: ComponentFixture<SaTabs>;

  const counters = (): HTMLElement[] =>
    Array.from(fixture.nativeElement.querySelectorAll('.sa-tab-count'));

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [SaTabs] }).compileComponents();
    fixture = TestBed.createComponent(SaTabs);
    fixture.componentRef.setInput('tabs', [
      { id: 'a', label: 'Abiertas', count: 3 },
      { id: 'b', label: 'Pendientes', count: 5, countTone: 'danger' },
      { id: 'c', label: 'Cerradas' },
    ] satisfies readonly SaTab[]);
    fixture.detectChanges();
  });

  it('solo pinta contador en las tabs que traen count, con el tono primario por defecto', () => {
    const [first, second] = counters();

    expect(counters()).toHaveLength(2);
    expect(first.textContent?.trim()).toBe('3');
    expect(first.classList.contains('bg-(--color-primary-500)')).toBe(true);
    expect(second.textContent?.trim()).toBe('5');
    expect(second.classList.contains('bg-(--app-status-busy)')).toBe(true);
    expect(second.classList.contains('bg-(--color-primary-500)')).toBe(false);
  });
});

describe('valor por defecto de SaTabs en la aplicación', () => {
  let fixture: ComponentFixture<SaTabs>;
  let component: SaTabs;
  let defaults: ComponentDefaultsService;

  beforeEach(async () => {
    TestBed.overrideComponent(SaTabs, { set: { imports: [], template: '' } });
    await TestBed.configureTestingModule({ imports: [SaTabs] }).compileComponents();
    defaults = TestBed.inject(ComponentDefaultsService);
    fixture = TestBed.createComponent(SaTabs);
    component = fixture.componentInstance;
    fixture.componentRef.setInput('tabs', TABS);
    fixture.componentRef.setInput('active', 'info');
    fixture.detectChanges();
  });

  it('se ve igual que siempre mientras no haya valor por defecto', () => {
    expect(component.resolvedVariant()).toBe('default');
    expect(component.resolvedSize()).toBe('default');
    expect(fixture.nativeElement.classList.contains('sa-tabs--pills')).toBe(false);
    expect(fixture.nativeElement.classList.contains('sa-tabs--compact')).toBe(false);
  });

  it('toma la variante y el tamaño por defecto, también en el host', () => {
    defaults.set({ tabs: { variant: 'pills', size: 'compact' } });
    fixture.detectChanges();
    expect(component.resolvedVariant()).toBe('pills');
    expect(component.resolvedSize()).toBe('compact');
    expect(fixture.nativeElement.classList.contains('sa-tabs--pills')).toBe(true);
    expect(fixture.nativeElement.classList.contains('sa-tabs--compact')).toBe(true);
  });

  it('conserva lo que dicen las pestañas sobre el valor por defecto', () => {
    defaults.set({ tabs: { variant: 'pills', size: 'compact' } });
    fixture.componentRef.setInput('variant', 'default');
    fixture.componentRef.setInput('size', 'default');
    fixture.detectChanges();
    expect(fixture.nativeElement.classList.contains('sa-tabs--pills')).toBe(false);
    expect(fixture.nativeElement.classList.contains('sa-tabs--compact')).toBe(false);
  });
});
