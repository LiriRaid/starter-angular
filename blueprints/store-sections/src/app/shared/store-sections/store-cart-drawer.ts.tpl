import { CdkTrapFocus } from '@angular/cdk/a11y';
import { ChangeDetectionStrategy, Component, ViewEncapsulation, input, model } from '@angular/core';

import { SaDrawer } from '@shared/components';

/**
 * El carrito en el `sa-drawer`, con los colores de la tienda. El panel va proyectado; la tienda lo abre sobre la ventana y
 * la vista previa del backoffice dentro de su marco (`contained`), con la misma animación.
 */
@Component({
  selector: '__PREFIX__-store-cart-drawer',
  imports: [CdkTrapFocus, SaDrawer],
  template: `
    <sa-drawer position="right" width="32rem" ariaLabel="Tu carrito" styleClass="store-cart-drawer" [closable]="false" [flush]="true" [contained]="contained()" [ariaModal]="!contained()" [(visible)]="visible">
      <div class="store-cart-drawer-content" [style]="colors()" [cdkTrapFocus]="!contained()">
        <ng-content />
      </div>
    </sa-drawer>
  `,
  styles: `
    /* Con el carrito abierto sobre la tienda, la página de debajo no se desplaza. */
    /* La tienda se desplaza dentro de __PREFIX__-root; el panel se monta fuera, en body. */
    body:has(dialog.store-cart-drawer[open]:not(.sa-drawer--contained)) __PREFIX__-root {
      overflow: hidden;
      scrollbar-gutter: stable;
    }

    /* El mismo oscurecido en la tienda y en la vista previa del admin. */
    .sa-drawer-backdrop:has(+ dialog.store-cart-drawer) {
      background: rgb(0 0 0 / 0.5);
    }

    .sa-drawer.store-cart-drawer {
      border: 0;
      pointer-events: auto;
    }

    .store-cart-drawer .sa-drawer-header {
      display: none;
    }

    .store-cart-drawer-content {
      height: 100%;
    }
  `,
  encapsulation: ViewEncapsulation.None,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreCartDrawer {
  readonly visible = model(false);
  readonly contained = input(false);
  /** Las variables de color de la tienda: el panel montado fuera de la página no las hereda. */
  readonly colors = input<Readonly<Record<string, string>>>({});
}
