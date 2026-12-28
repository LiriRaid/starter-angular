import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { StoreDesignService } from '@shared/store-design/store-design.service';
import type { StoreModeChoice, StorePart } from '@shared/store-design/store-theme';
import { SaSelect, SaTabs, SaToggle, type SaTab } from '@shared/components';
import { StoreColorSelect } from './store-color-select';
import { StorePaletteEditor } from './store-palette-editor';

const PARTS: readonly { readonly id: StorePart; readonly label: string; readonly auto: string }[] =
  [
    { id: 'primary', label: 'Principal', auto: 'El de la tienda' },
    { id: 'background', label: 'Fondo de la página', auto: 'El de la tienda' },
    { id: 'header', label: 'Header', auto: 'El de la tienda' },
    { id: 'sections', label: 'Secciones', auto: 'El de la tienda' },
  ];

/** Los colores de la tienda: el de cada parte, en claro y en oscuro, y con qué modo abre. */
@Component({
  selector: '__PREFIX__-store-colors',
  imports: [FormsModule, SaSelect, SaTabs, SaToggle, StoreColorSelect, StorePaletteEditor],
  templateUrl: './store-colors.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreColors {
  protected readonly design = inject(StoreDesignService);

  protected readonly parts = PARTS;
  protected readonly modes: readonly SaTab[] = [
    { id: 'light', label: 'Claro', icon: 'Sun' },
    { id: 'dark', label: 'Oscuro', icon: 'Moon' },
  ];
  protected readonly modeOptions: { label: string; value: StoreModeChoice }[] = [
    { label: 'Sistema', value: 'system' },
    { label: 'Claro', value: 'light' },
    { label: 'Oscuro', value: 'dark' },
  ];

  showMode(id: string): void {
    this.design.showMode(id === 'dark' ? 'dark' : 'light');
  }
}
