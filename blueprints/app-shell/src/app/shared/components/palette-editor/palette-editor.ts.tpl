import { ChangeDetectionStrategy, Component, computed, inject, input, signal } from '@angular/core';

import { ThemePaletteService } from '@core/design-preferences/theme-palette.service';
import { MAX_CUSTOM_COLORS, normalizeHex, type PaletteGroup } from '@core/theme/theme-palette';
import { SaButton, SaInput, SaToggle } from '@shared/components';
import { AlertService } from '@shared/services/alert.service';

/** Los colores de un grupo de la paleta: cada uno se enciende o se apaga, y los agregados además se borran. Debajo, el formulario para agregar otro. */
@Component({
  selector: '__PREFIX__-palette-editor',
  imports: [SaButton, SaInput, SaToggle],
  templateUrl: './palette-editor.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class PaletteEditor {
  private readonly alerts = inject(AlertService);
  private readonly backofficePalette = inject(ThemePaletteService);
  /** Permite reutilizar el editor de componentes SA con otra paleta sin modificar el tema global. */
  readonly source = input<PaletteEditorSource>();
  protected readonly service = computed(() => this.source() ?? this.backofficePalette);

  readonly group = input.required<PaletteGroup>();
  readonly colors = computed(() => this.service().colors()[this.group()]);
  readonly isFull = computed(
    () => this.service().palette()[this.group()].custom.length >= MAX_CUSTOM_COLORS,
  );

  readonly name = signal('');
  readonly hex = signal('');
  readonly error = signal('');
  setHex(value: string): void {
    this.hex.set(value);
    this.error.set('');
  }

  add(event: Event): void {
    event.preventDefault();
    const color = normalizeHex(this.hex());
    if (!color) {
      this.error.set('Escribe un color como #d4b072 o elígelo en el cuadro.');
      this.alerts.showWarning('Color no válido', this.error());
      return;
    }
    const repeated = this.service().findCustom(this.group(), color);
    if (repeated) {
      this.error.set(`Ese color ya está agregado: ${repeated}.`);
      this.alerts.showWarning('Color repetido', this.error());
      return;
    }
    this.service().add(this.group(), this.name(), color);
    this.alerts.showSuccess('Color agregado', 'Guarda los cambios para conservarlo.');
    this.name.set('');
    this.setHex('');
  }
}

export type PaletteEditorSource = Pick<
  ThemePaletteService,
  'palette' | 'colors' | 'isEnabled' | 'isLast' | 'toggle' | 'findCustom' | 'add' | 'remove'
>;
