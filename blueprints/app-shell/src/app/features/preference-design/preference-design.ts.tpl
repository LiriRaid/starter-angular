import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';

import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import { ThemePaletteService } from '@core/design-preferences/theme-palette.service';
import { SaButton, SaModal, SaTabs, type SaTab } from '@shared/components';
import { AppearanceTab } from './tabs/appearance-tab';
import { OtherTab } from './tabs/other-tab';
import { ThemeTab } from './tabs/theme-tab';
import { UiTab } from './tabs/ui-tab';

/**
 * Preferencias de diseño (ADR-0010): una página, no un drawer. Cada pestaña cambia el diseño en
 * tiempo real; "Guardar cambios" lo conserva al recargar y "Restablecer" devuelve a fábrica, y guarda, solo lo de la
 * pestaña abierta. La página llena el alto que deja el layout: la pestaña hace scroll y los botones quedan abajo.
 */
@Component({
  selector: '__PREFIX__-preference-design',
  imports: [SaButton, SaModal, SaTabs, AppearanceTab, ThemeTab, UiTab, OtherTab],
  templateUrl: './preference-design.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { class: 'absolute inset-0 flex min-h-128 flex-col' },
})
export class PreferenceDesign {
  readonly designPreferences = inject(DesignPreferencesService);
  private readonly palette = inject(ThemePaletteService);

  readonly tabs: readonly SaTab[] = [
    { id: 'appearance', label: 'Apariencia' },
    { id: 'theme', label: 'Tema' },
    { id: 'ui', label: 'UI' },
    { id: 'other', label: 'Otros' },
  ];

  readonly activeTab = signal('appearance');
  readonly activeLabel = computed(() => this.tabs.find((tab) => tab.id === this.activeTab())?.label ?? '');

  save(): Promise<void> {
    return this.designPreferences.save();
  }

  /** Los colores agregados que se borrarían; con alguno, "Restablecer" de Tema pregunta antes. */
  readonly addedColors = this.palette.addedCount;
  readonly confirmingReset = signal(false);

  async askReset(): Promise<void> {
    if (this.activeTab() === 'theme' && this.addedColors() > 0) this.confirmingReset.set(true);
    else await this.reset();
  }

  reset(): Promise<void> {
    this.confirmingReset.set(false);
    return this.designPreferences.reset(this.activeTab());
  }
}
