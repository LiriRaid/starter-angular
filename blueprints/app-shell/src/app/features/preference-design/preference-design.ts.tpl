import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';

import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import { ThemePaletteService } from '@core/design-preferences/theme-palette.service';
import { SaButton, SaModal, SaTabs, type SaTab } from '@shared/components';
import { AlertService } from '@shared/services/alert.service';
import { AppearanceTab } from './tabs/appearance-tab';
import { OtherTab } from './tabs/other-tab';
import { ThemeTab } from './tabs/theme-tab';
import { UiTab } from './tabs/ui-tab';

/**
 * Preferencias de diseño: una página, no un drawer. Cada pestaña cambia el diseño en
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
  private readonly alerts = inject(AlertService);
  private readonly palette = inject(ThemePaletteService);

  readonly tabs: readonly SaTab[] = [
    { id: 'appearance', label: 'Apariencia' },
    { id: 'theme', label: 'Tema' },
    { id: 'ui', label: 'UI' },
    { id: 'other', label: 'Otros' },
  ];

  readonly activeTab = signal('appearance');
  readonly activeLabel = computed(() => this.tabs.find((tab) => tab.id === this.activeTab())?.label ?? '');

  /** Cada pestaña se abre desde arriba, aunque la anterior estuviera desplazada. */
  openTab(id: string, content: HTMLElement): void {
    this.activeTab.set(id);
    content.scrollTop = 0;
  }

  async save(): Promise<void> {
    const saved = await this.designPreferences.save();
    if (saved) this.alerts.showSuccess('Cambios guardados', 'El diseño de la plataforma se actualizó.');
    else if (saved === false) this.alerts.showError('No se guardaron los cambios', 'No se pudo guardar el diseño. Inténtalo de nuevo.');
  }

  /** Los colores agregados que se borrarían; con alguno, "Restablecer" de Tema pregunta antes. */
  readonly addedColors = this.palette.addedCount;
  readonly confirmingReset = signal(false);

  async askReset(): Promise<void> {
    if (this.activeTab() === 'theme' && this.addedColors() > 0) this.confirmingReset.set(true);
    else await this.reset();
  }

  async reset(): Promise<void> {
    this.confirmingReset.set(false);
    const saved = await this.designPreferences.reset(this.activeTab());
    if (saved) this.alerts.showSuccess('Diseño restablecido', 'Se guardaron los valores predeterminados.');
    else if (saved === false) this.alerts.showError('No se guardaron los cambios', 'No se pudo restablecer el diseño. Inténtalo de nuevo.');
  }
}
