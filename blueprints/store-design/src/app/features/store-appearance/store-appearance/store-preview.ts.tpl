import { ChangeDetectionStrategy, Component, computed, inject, input, output } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { StoreDesignService } from '@core/store-design/store-design.service';
import { FACTORY_STORE_LOOK, storeVariables, type StoreLook, type StoreMode } from '@core/store-design/store-theme';
import { SaIcon } from '@shared/components';
import { StoreSections } from '@shared/store-sections/store-sections';

/**
 * La portada de la tienda dibujada con el borrador, dentro del backoffice: las mismas secciones que dibuja la tienda
 * (`shared/store-sections`), con sus enlaces quietos. Cada sección pasa a su aspecto de móvil según el ancho que tiene.
 */
@Component({
  selector: '__PREFIX__-store-preview',
  imports: [SaIcon, StoreSections],
  template: `
    @if (hasVisible()) {
      <__PREFIX__-store-sections [sections]="sections()" [look]="look()" [preview]="true" [previewDevice]="device()" (imageFramingChange)="design.setImageFocus($event.sectionId, $event.image, $event.device, $event.focus)" (modeChange)="modeChange.emit($event)" />
    } @else {
      <div class="store-preview-empty" [style]="pageStyle()">
        <sa-icon name="Monitor" size="32" color="var(--store-subtle)" />
        <p>Las secciones visibles de la portada se ven aquí mientras las editas.</p>
      </div>
    }
  `,
  styleUrl: './store-preview.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StorePreview {
  protected readonly design = inject(StoreDesignService);
  readonly sections = input.required<readonly StoreSection[]>();
  /** Los colores con los que se pinta; sin ellos, los de fábrica. */
  readonly look = input<StoreLook>(FACTORY_STORE_LOOK);
  readonly device = input<'desktop' | 'mobile'>('desktop');

  /** Se pulsó el botón del header que cambia entre claro y oscuro. */
  readonly modeChange = output<StoreMode>();

  protected readonly hasVisible = computed(() => this.sections().some((section) => section.visible));
  protected readonly pageStyle = computed(() => storeVariables(this.look()));
}
