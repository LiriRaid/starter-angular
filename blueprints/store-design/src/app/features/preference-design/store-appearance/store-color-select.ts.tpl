import { ChangeDetectionStrategy, Component, computed, inject, input, output } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { StoreDesignService } from '@core/store-design/store-design.service';
import { resolveStoreColor, type StoreColorRef, type StorePlace } from '@core/store-design/store-theme';
import type { PaletteGroup } from '@core/theme/theme-palette';
import { ThemeService } from '@core/theme/theme.service';
import { StorePaletteService } from '@core/store-design/store-palette.service';
import { SaSelect } from '@shared/components';

const AUTO = 'auto';

/** Elige un color de la paleta para una parte de la tienda. Cada opción enseña el color tal como queda en el modo que se mira. */
@Component({
  selector: '__PREFIX__-store-color-select',
  imports: [FormsModule, SaSelect],
  template: `<sa-select [inputId]="inputId()" [label]="label()" variant="on" [options]="options()" optionLabel="label" optionValue="value" optionColor="color" optionShape="swatch" [searchable]="false" [ngModel]="selected()" (ngModelChange)="choose($event)" />`,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreColorSelect {
  private readonly design = inject(StoreDesignService);
  private readonly theme = inject(ThemeService);
  private readonly storePalette = inject(StorePaletteService);

  readonly inputId = input.required<string>();
  readonly label = input.required<string>();
  readonly place = input.required<StorePlace>();
  /** Los selectores de secciones solo ofrecen la paleta propia de Ecommerce; el tema conserva la opción actual del Backoffice. */
  readonly paletteSource = input<'all' | 'ecommerce'>('all');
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
    const groupForPlace: PaletteGroup = this.place() === 'primary' || this.place() === 'text' ? 'primary' : 'surface';
    const enabled: Record<PaletteGroup, ReadonlySet<string>> = { primary: new Set(this.storePalette.colors().primary.filter((color) => this.storePalette.isEnabled('primary', color.key)).map((color) => color.key)), surface: new Set(this.storePalette.colors().surface.filter((color) => this.storePalette.isEnabled('surface', color.key)).map((color) => color.key)) };
    const group = (id: PaletteGroup, suffix: string) =>
      look.palette[id].flatMap((color) => {
        const value: StoreColorRef = `${id}:${color.key}`;
        const on = enabled[id].has(color.key);
        if (!on && value !== this.value()) return [];
        const label = color.custom ? color.label : `${color.label} · ${suffix}`;
        return [{ label: on ? label : `${label} (apagado)`, value: value as string, color: resolveStoreColor(value, look, this.place()) }];
      });
    if (this.paletteSource() === 'ecommerce') {
      const choices = group(groupForPlace, groupForPlace === 'primary' ? 'principal' : 'superficie');
      return [{ label: this.autoLabel(), value: AUTO, color: undefined }, ...choices];
    }
    const primary = group('primary', 'principal');
    const surface = group('surface', 'superficie');
    const backofficeGroup: PaletteGroup = this.place() === 'primary' ? 'primary' : 'surface';
    const backofficeKey = backofficeGroup === 'primary' ? this.theme.primaryColorKey() : this.theme.surfaceColorKey();
    const backofficeColor = this.theme.paletteColors()[backofficeGroup].find((color) => color.key === backofficeKey);
    const backofficeValue = backofficeColor ? `backoffice:${backofficeGroup}:${backofficeColor.key}` as StoreColorRef : undefined;
    const backoffice = backofficeColor && backofficeValue ? [{ label: `El del backoffice · ${backofficeColor.label}`, value: backofficeValue, color: resolveStoreColor(backofficeValue, look, this.place()) }] : [];
    return [{ label: this.autoLabel(), value: AUTO, color: undefined }, ...backoffice, ...(groupForPlace === 'primary' ? [...primary, ...surface] : [...surface, ...primary])];
  });

  /** Un color que se borró de la paleta se lee como lo que se pinta: el de fábrica. */
  readonly selected = computed(() => this.options().find((option) => option.value === this.value())?.value ?? AUTO);

  choose(value: string): void {
    this.valueChange.emit(value === AUTO ? undefined : (value as StoreColorRef));
  }
}
