import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';
import type { PaletteGroup } from '@core/theme/theme-palette';
import { StorePaletteService } from '@shared/store-design/store-palette.service';
import { SaButton, SaDivider } from '@shared/components';
import { PaletteEditor } from '@shared/components/palette-editor/palette-editor';

@Component({
  selector: '__PREFIX__-store-palette-editor',
  imports: [PaletteEditor, SaButton, SaDivider],
  templateUrl: './store-palette-editor.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StorePaletteEditor {
  protected readonly palette = inject(StorePaletteService);
  protected readonly editing = signal<PaletteGroup | null>(null);
  protected readonly primaryColors = computed(() => this.palette.offeredColors().primary);
  protected readonly surfaceColors = computed(() => this.palette.offeredColors().surface);

  toggleEditor(group: PaletteGroup): void {
    this.editing.update((open) => (open === group ? null : group));
  }
}
