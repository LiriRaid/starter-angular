import { signal } from '@angular/core';
import { provideRouter } from '@angular/router';
import { TestBed } from '@angular/core/testing';
import { DesignPreferencesService, type DesignPreferences } from '@core/design-preferences/design-preferences.service';
import { DESIGN_PREFERENCES_STORE, type DesignPreferencesDocument, type DesignPreferencesStore } from '@core/design-preferences/design-preferences.store';
import { ENABLED_LAYOUT_MODES, LAYOUT_MODES } from '@core/design-preferences/layout-modes';
import { ThemePaletteService } from '@core/design-preferences/theme-palette.service';
import { AlertService } from '@shared/services/alert.service';
import { PreferenceDesign } from './preference-design';

class FakeStore implements DesignPreferencesStore {
  readonly canSave = signal(true);
  readonly saves: DesignPreferences[] = [];
  load = vi.fn(async (): Promise<DesignPreferencesDocument | null> => null);
  save = vi.fn(async (preferences: DesignPreferences): Promise<DesignPreferencesDocument> => {
    this.saves.push(preferences);
    return { version: `v${this.saves.length}`, preferences };
  });
}

/** Dibujar las pestañas es lento en un equipo cargado: los 5 s por defecto no bastan. */
const SLOW_RENDER_MS = 20_000;

describe('PreferenceDesign', () => {
  let service: DesignPreferencesService;
  let store: FakeStore;

  const render = async () => {
    const fixture = TestBed.createComponent(PreferenceDesign);
    await fixture.whenStable();
    return fixture;
  };

  const layoutCards = (fixture: { nativeElement: unknown }): HTMLButtonElement[] => Array.from((fixture.nativeElement as HTMLElement).querySelectorAll<HTMLButtonElement>('.layout-card'));

  beforeEach(async () => {
    store = new FakeStore();
    await TestBed.configureTestingModule({
      imports: [PreferenceDesign],
      providers: [provideRouter([]), { provide: DESIGN_PREFERENCES_STORE, useValue: store }],
    }).compileComponents();
    service = TestBed.inject(DesignPreferencesService);
    await service.initialize();
  });

  it('dice si los cambios se guardaron, con las palabras de la plataforma', async () => {
    const fixture = await render();
    const alerts = TestBed.inject(AlertService);
    const success = vi.spyOn(alerts, 'showSuccess');
    const failure = vi.spyOn(alerts, 'showError');
    await fixture.componentInstance.save();
    expect(success).toHaveBeenCalledWith('Cambios guardados', 'El diseño de la plataforma se actualizó.');
    store.save.mockRejectedValueOnce(new Error('offline'));
    await fixture.componentInstance.save();
    expect(failure).toHaveBeenCalledWith('No se guardaron los cambios', 'No se pudo guardar el diseño. Inténtalo de nuevo.');
  });

  it('abre cada pestaña desde arriba, aunque la anterior estuviera desplazada', async () => {
    const fixture = await render();
    const content = (fixture.nativeElement as HTMLElement).querySelector<HTMLElement>('[data-tab-content]')!;
    content.scrollTop = 400;
    fixture.componentInstance.openTab('theme', content);
    expect(content.scrollTop).toBe(0);
    expect(fixture.componentInstance.activeTab()).toBe('theme');
  });

  it('muestra el título y las cuatro pestañas de las preferencias de diseño', async () => {
    const fixture = await render();
    const compiled = fixture.nativeElement as HTMLElement;
    expect(compiled.querySelector('h1')?.textContent).toContain('Preferencias de Diseño');
    expect(fixture.componentInstance.tabs.map((tab) => tab.label)).toEqual(['Apariencia', 'Tema', 'UI', 'Otros']);
    expect(compiled.querySelector('sa-tabs')).not.toBeNull();
  }, SLOW_RENDER_MS);

  it('arranca en la pestaña de apariencia con todas las disposiciones listadas y las habilitadas disponibles', async () => {
    const fixture = await render();
    const cards = layoutCards(fixture);
    expect(cards).toHaveLength(LAYOUT_MODES.filter((mode) => !mode.built || ENABLED_LAYOUT_MODES.includes(mode.id)).length);
    expect(cards.filter((card) => !card.disabled)).toHaveLength(ENABLED_LAYOUT_MODES.length);
    expect(cards.filter((card) => card.getAttribute('aria-pressed') === 'true')).toHaveLength(1);
    expect(cards.find((card) => card.getAttribute('aria-pressed') === 'true')?.textContent).toContain('Flotante (ancho)');
  });

  it('marca como en construcción las disposiciones que aún no están hechas', async () => {
    const fixture = await render();
    const pending = LAYOUT_MODES.filter((mode) => !mode.built).length;
    const text = (fixture.nativeElement as HTMLElement).textContent ?? '';
    expect(text.split('En construcción').length - 1).toBe(pending);
  });

  it('aplica una disposición en tiempo real al pulsar su tarjeta', async () => {
    const fixture = await render();
    for (const id of ENABLED_LAYOUT_MODES) {
      const card = layoutCards(fixture).find((element) => element.dataset['layout'] === id);
      card?.click();
      await fixture.whenStable();
      expect(service.preferences().layout).toBe(id);
      expect(document.documentElement.getAttribute('data-layout')).toBe(id);
      expect(layoutCards(fixture).find((element) => element.dataset['layout'] === id)?.getAttribute('aria-pressed')).toBe('true');
    }
  });

  it('muestra los valores de la pestaña UI y aplica uno en tiempo real', async () => {
    const fixture = await render();
    fixture.componentInstance.activeTab.set('ui');
    await fixture.whenStable();
    const compiled = fixture.nativeElement as HTMLElement;
    expect(compiled.textContent).toContain('Radio de bordes');
    const sharp = Array.from(compiled.querySelectorAll('button')).find((button) => button.textContent?.trim() === 'Recto');
    sharp?.click();
    expect(service.preferences().radius).toBe('sharp');
    expect(document.documentElement.style.getPropertyValue('--sa-ui-radius-scale')).toBe('0.25');
  }, SLOW_RENDER_MS);

  it('apaga las migas desde la pestaña de otros', async () => {
    const fixture = await render();
    fixture.componentInstance.activeTab.set('other');
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Mostrar breadcrumb');
    service.set('showBreadcrumb', false);
    expect(service.preferences().showBreadcrumb).toBe(false);
  });

  it('deshabilita "Mostrar breadcrumb" en una disposición compacta, dice por qué y conserva su valor', async () => {
    const fixture = await render();
    fixture.componentInstance.activeTab.set('other');
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    const toggle = () => element.querySelector<HTMLButtonElement>('button[aria-label="Mostrar breadcrumb"]');
    expect(toggle()?.disabled).toBe(false);

    service.set('layout', 'compact-joined');
    await fixture.whenStable();
    expect(toggle()?.disabled).toBe(true);
    expect(element.textContent).toContain('buscador');
    expect(service.preferences().showBreadcrumb).toBe(true);

    service.set('layout', 'floating-wide');
    await fixture.whenStable();
    expect(toggle()?.disabled).toBe(false);
    expect(element.textContent).not.toContain('buscador');
  });

  it('guarda lo que hay en pantalla con el almacén y ofrece los cambios solo cuando los hay', async () => {
    const fixture = await render();
    const component = fixture.componentInstance;
    expect(service.hasChanges()).toBe(false);
    service.set('density', 'compact');
    expect(service.hasChanges()).toBe(true);
    await component.save();
    expect(service.hasChanges()).toBe(false);
    expect(store.saves[0].density).toBe('compact');
  });

  it('dice que los cambios son para toda la plataforma y que a los demás se les avisará que recarguen', async () => {
    const fixture = await render();
    service.set('density', 'compact');
    await fixture.whenStable();
    const text = (fixture.nativeElement as HTMLElement).textContent ?? '';
    expect(text).toContain('Hay cambios sin guardar');
    expect(text).toContain('toda la plataforma');
  });

  it('no ofrece guardar a quien el almacén no se lo permite', async () => {
    const fixture = await render();
    store.canSave.set(false);
    service.set('density', 'compact');
    await fixture.whenStable();
    const save = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('button')).find((button) => button.textContent?.includes('Guardar cambios'));
    expect(save?.disabled).toBe(true);
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('No tienes permiso para guardar');
  });

  it('muestra cuando el guardado no se completó', async () => {
    const fixture = await render();
    store.save.mockRejectedValueOnce(new Error('500'));
    service.set('density', 'compact');
    await fixture.componentInstance.save();
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('No se pudo guardar');
  });

  it('restablece y guarda solo lo que cubre la pestaña abierta', async () => {
    const fixture = await render();
    service.set('fontSize', 'large');
    service.set('animations', false);
    fixture.componentInstance.activeTab.set('ui');
    await fixture.componentInstance.reset();
    expect(service.preferences()).toMatchObject({ fontSize: 'normal', animations: false });
    expect(store.saves.at(-1)).toMatchObject({ fontSize: 'normal', animations: true });
    expect(service.hasChanges()).toBe(true);
  }, SLOW_RENDER_MS);

  it('pregunta antes de que restablecer el tema borre los colores añadidos', async () => {
    const fixture = await render();
    const palette = TestBed.inject(ThemePaletteService);
    fixture.componentInstance.activeTab.set('theme');
    palette.add('primary', 'Dorado', '#d4b072');
    await fixture.whenStable();
    await fixture.componentInstance.askReset();
    expect(fixture.componentInstance.confirmingReset()).toBe(true);
    expect(palette.addedCount()).toBe(1);
    expect(store.saves).toHaveLength(0);
    await fixture.componentInstance.reset();
    expect(fixture.componentInstance.confirmingReset()).toBe(false);
    expect(palette.addedCount()).toBe(0);
    expect(store.saves).toHaveLength(1);
    await fixture.componentInstance.askReset();
    expect(store.saves).toHaveLength(2);
  }, SLOW_RENDER_MS);

  it('dice de qué pestaña es el botón de restablecer y deja los botones fuera de lo que se desplaza', async () => {
    const fixture = await render();
    fixture.componentInstance.activeTab.set('theme');
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    const reset = Array.from(element.querySelectorAll('button')).find((button) => button.textContent?.trim() === 'Restablecer');
    expect(reset?.getAttribute('aria-label')).toBe('Restablecer Tema');
    expect(element.querySelector('[data-tab-content] footer')).toBeNull();
    expect(element.querySelector('footer')).not.toBeNull();
  });
});
