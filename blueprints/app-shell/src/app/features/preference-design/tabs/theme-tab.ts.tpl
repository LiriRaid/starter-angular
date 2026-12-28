import { ChangeDetectionStrategy, Component, inject, signal } from '@angular/core';

import type { PaletteGroup } from '@core/theme/theme-palette';
import { ThemeService } from '@core/theme/theme.service';
import { SaButton, SaDivider } from '@shared/components';
import { PaletteEditor } from '@shared/components/palette-editor/palette-editor';
import { ColorSwatches, ModeSwitch } from './theme-controls';

/**
 * El tema: cada quien elige su color, su superficie y su modo, que se guardan en su navegador. Qué colores se ofrecen es la
 * paleta de la plataforma, que se abre desde cada fila y se guarda con "Guardar cambios".
 */
@Component({
  selector: '__PREFIX__-theme-tab',
  imports: [ColorSwatches, ModeSwitch, PaletteEditor, SaButton, SaDivider],
  templateUrl: './theme-tab.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ThemeTab {
  readonly themeService = inject(ThemeService);

  /** El grupo cuya paleta está abierta; uno a la vez. */
  readonly editing = signal<PaletteGroup | null>(null);

  toggleEditor(group: PaletteGroup): void {
    this.editing.update((open) => (open === group ? null : group));
  }
}
