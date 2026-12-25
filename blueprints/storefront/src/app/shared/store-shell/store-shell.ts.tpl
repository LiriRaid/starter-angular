import { ChangeDetectionStrategy, Component, computed, inject, input } from '@angular/core';

import { HOME_PAGE, pageSections } from '@shared/store-design/store-pages';
import { bothModeVariables } from '@shared/store-design/store-theme';
import { useStoreScrollbar } from '@shared/storefront/store-scrollbar';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { StorePageFrame } from '@shared/store-sections/store-page-frame';

/**
 * El header y el footer publicados alrededor de las páginas que no salen del diseño (la cuenta y el pedido), con los colores
 * y el modo de la tienda.
 */
@Component({
  selector: '__PREFIX__-store-shell',
  imports: [StorePageFrame],
  template: `
    <main class="store-shell" [style]="style()">
      <__PREFIX__-store-page-frame [wide]="wide()" [fit]="fit()" [centered]="centered()" [sections]="sections()" [look]="store.look()" (modeChange)="store.setMode($event)">
        <ng-content />
      </__PREFIX__-store-page-frame>
    </main>
  `,
  styles: `
    .store-shell {
      display: flex;
      min-height: 100dvh;
      flex-direction: column;
    }

    __PREFIX__-store-page-frame {
      flex: 1 0 auto;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreShell {
  readonly wide = input(false);
  readonly fit = input(false);
  readonly centered = input(false);
  protected readonly store = inject(StorefrontService);
  protected readonly sections = computed(() => pageSections(this.store.design(), HOME_PAGE.id));
  protected readonly style = computed(() => bothModeVariables(this.store.look()));

  constructor() {
    useStoreScrollbar();
  }
}
