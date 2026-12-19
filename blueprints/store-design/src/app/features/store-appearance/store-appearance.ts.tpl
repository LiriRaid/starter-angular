import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import { SaButton } from '@shared/components';
import { StoreAppearanceTab } from './tabs/store-appearance-tab';

/** Editor independiente de la portada del ecommerce. */
@Component({
  selector: '__PREFIX__-store-appearance',
  imports: [SaButton, StoreAppearanceTab],
  templateUrl: './store-appearance.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { class: 'absolute inset-0 flex min-h-128 flex-col' },
})
export class StoreAppearance {
  readonly preferences = inject(DesignPreferencesService);
  save(): Promise<void> { return this.preferences.save(); }
  reset(): Promise<void> { return this.preferences.reset('store-appearance'); }
}
