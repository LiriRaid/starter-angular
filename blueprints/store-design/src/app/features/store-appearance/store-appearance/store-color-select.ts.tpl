import { ChangeDetectionStrategy, Component, computed, inject, input, output } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { StoreDesignService } from '@shared/store-design/store-design.service';
import {
  resolveStoreColor,
  type StoreColorRef,
  type StorePlace,
  WHITE_TEXT,
} from '@shared/store-design/store-theme';
import type { PaletteGroup } from '@core/theme/theme-palette';
import { StorePaletteService } from '@shared/store-design/store-palette.service';
import { SaSelect } from '@shared/components';

const AUTO = 'auto';

/** Elige un color de la paleta para una parte de la tienda. Cada opción enseña el color tal como queda en el modo que se mira. */
@Component({
  selector: '__PREFIX__-store-color-select',
  imports: [FormsModule, SaSelect],
  template: `<sa-select
    [inputId]="inputId()"
    [label]="label()"
    variant="on"
    [options]="options()"
    optionLabel="label"
    optionValue="value"
    optionColor="color"
    optionShape="swatch"
    [searchable]="false"
    [ngModel]="selected()"
    (ngModelChange)="choose($event)"
  />`,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreColorSelect {
  private readonly design = inject(StoreDesignService);
  private readonly storePalette = inject(StorePaletteService);

  readonly inputId = input.required<string>();
  readonly label = input.required<string>();
  readonly place = input.required<StorePlace>();
  readonly value = input<StoreColorRef | undefined>(undefined);
  /** Cómo se llama no elegir ninguno. */
  readonly autoLabel = input('El de la tienda');

  readonly valueChange = output<StoreColorRef | undefined>();

  /**
   * Los colores encendidos y, si está apagado, el que ya lleva la parte. Primero el grupo que más se usa en ella; los que
   * trae la aplicación dicen el suyo, porque hay colores que se llaman igual.
   */
  readonly options = computed(() => {
    const look = this.design.look();
    const groupForPlace: PaletteGroup =
      this.place() === 'primary' || this.place() === 'text' ? 'primary' : 'surface';
    const enabled: Record<PaletteGroup, ReadonlySet<string>> = {
      primary: new Set(
        this.storePalette
          .colors()
          .primary.filter((color) => this.storePalette.isEnabled('primary', color.key))
          .map((color) => color.key),
      ),
      surface: new Set(
        this.storePalette
          .colors()
          .surface.filter((color) => this.storePalette.isEnabled('surface', color.key))
          .map((color) => color.key),
      ),
    };
    const group = (id: PaletteGroup, suffix: string) =>
      look.palette[id].flatMap((color) => {
        const value: StoreColorRef = `${id}:${color.key}`;
        const on = enabled[id].has(color.key);
        if (!on && value !== this.value()) return [];
        const label = color.custom ? color.label : `${color.label} · ${suffix}`;
        return [
          {
            label: on ? label : `${label} (apagado)`,
            value: value as string,
            color: resolveStoreColor(value, look, this.place()),
          },
        ];
      });
    const choices = group(groupForPlace, groupForPlace === 'primary' ? 'principal' : 'superficie');
    // El blanco de antes, cuando no venía de la paleta: se sigue nombrando donde ya está puesto.
    const before = this.value() === WHITE_TEXT ? [{ label: 'Blanco', value: WHITE_TEXT as string, color: '#ffffff' }] : [];
    return [{ label: this.autoLabel(), value: AUTO, color: undefined }, ...before, ...choices];
  });

  /** Un color que se borró de la paleta se lee como lo que se pinta: el de fábrica. */
  readonly selected = computed(
    () => this.options().find((option) => option.value === this.value())?.value ?? AUTO,
  );

  choose(value: string): void {
    this.valueChange.emit(value === AUTO ? undefined : (value as StoreColorRef));
  }
}
