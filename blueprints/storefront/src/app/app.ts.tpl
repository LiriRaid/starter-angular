import { DOCUMENT, Component, ChangeDetectionStrategy, inject, signal } from '@angular/core';
import { RouterOutlet } from '@angular/router';
import { CartService } from '@shared/cart/cart.service';
import { CartDrawer } from '@features/cart/cart-drawer';
import { ChatPlaceholder } from '@features/chat/chat-placeholder';
import { ChatWidget } from '@features/chat/chat-widget';
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';
import { SaToast } from '@shared/components/sa-toast/sa-toast';
import { AlertService } from '@shared/services/alert.service';

@Component({
  imports: [RouterOutlet, CartDrawer, ChatPlaceholder, ChatWidget, SaNativeButton, SaToast],
  selector: '__PREFIX__-root',
  // El carrito no se descarga con la primera página; se adelanta cuando el navegador queda libre.
  template: '<router-outlet />@defer (when cart.open(); prefetch on idle) { <__PREFIX__-cart-drawer /> } @error { <p role="alert" class="cart-failed">No pudimos abrir el carrito. <button sa-button type="button" (click)="reload()">Recargar la página</button></p> }@defer (when alerts.toastActive(); prefetch on idle) { <sa-toast /> }@defer (on idle; on interaction) { <__PREFIX__-chat-widget [startOpen]="chatWanted()" /> } @placeholder { <__PREFIX__-chat-placeholder (pressed)="chatWanted.set(true)" /> }',
  styles: `
    .cart-failed {
      position: fixed;
      z-index: 1100;
      right: 1rem;
      bottom: 1rem;
      padding: 0.75rem 1rem;
      border: 1px solid var(--store-border, #555);
      border-radius: 0.75rem;
      color: var(--store-text, #f5f1ea);
      background: var(--store-bg, #161412);
    }

    .cart-failed button {
      text-decoration: underline;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class App {
  protected readonly alerts = inject(AlertService);
  protected readonly cart = inject(CartService);
  private readonly document = inject(DOCUMENT);
  /** Lo pulsaron antes de que el chat terminara de bajar: se abre al llegar. */
  protected readonly chatWanted = signal(false);

  /** Sin red o tras publicar una versión nueva el trozo del carrito no baja; recargar lo trae. */
  protected reload(): void {
    this.document.location.reload();
  }
}
