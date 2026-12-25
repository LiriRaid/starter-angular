import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import { StoreDesignService } from '@shared/store-design/store-design.service';
import { SaButton } from '@shared/components';
import { AlertService } from '@shared/services/alert.service';
import { ProductsService } from '@shared/products/products.service';
import { MediaDecisionDialog } from '@shared/media-library/media-decision-dialog';
import { StoreAppearanceTab } from './tabs/store-appearance-tab';

/** Editor independiente de la portada del ecommerce. */
@Component({
  selector: '__PREFIX__-store-appearance',
  imports: [SaButton, StoreAppearanceTab, MediaDecisionDialog],
  templateUrl: './store-appearance.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { class: 'block' },
})
export class StoreAppearance {
  readonly preferences = inject(DesignPreferencesService);
  readonly design = inject(StoreDesignService);
  private readonly alerts = inject(AlertService);

  constructor() {
    // La vista previa dibuja los productos publicados; si no se pueden leer, sigue con los de muestra.
    void inject(ProductsService).load().catch(() => undefined);
  }

  async save(): Promise<void> {
    const saved = await this.preferences.save();
    if (saved) this.alerts.showSuccess('Cambios guardados', 'El diseño de la tienda se actualizó.');
    else if (saved === false) this.alerts.showError('No se guardaron los cambios', 'No se pudo guardar el diseño. Inténtalo de nuevo.');
  }

  /**
   * "Restablecer" deshace la última acción y nada más: no vacía la tienda ni guarda, lo publicado cambia con "Guardar cambios".
   * El aviso trae un "Deshacer" para volver a hacer lo que se acaba de restablecer si no debía.
   */
  restore(): void {
    const label = this.design.undo();
    if (!label) return;
    // Un solo "Deshacer" a la vista: el de un aviso anterior rehacería otro paso que el que nombra.
    this.alerts.clear();
    this.alerts.showInfo('Acción restablecida', `Se deshizo: ${label}.`, { label: 'Deshacer', execute: () => this.design.redo() }, 8000);
  }
}
