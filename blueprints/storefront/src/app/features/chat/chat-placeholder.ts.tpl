import { ChangeDetectionStrategy, Component, computed, inject, output } from '@angular/core';

import { StorefrontService } from '@shared/storefront/storefront.service';
import { storeChat } from '@shared/store-design/store-design';
import { bothModeVariables } from '@shared/store-design/store-theme';
import { SaButton } from '@shared/components/sa-button/sa-button';
import { SaTooltip } from '@shared/components/sa-tooltip/sa-tooltip.directive';

/**
 * El botón del chat desde la primera pintura, también en el servidor: el chat de verdad se descarga después y lo
 * reemplaza en el mismo sitio, sin que aparezca de golpe.
 */
@Component({
  selector: '__PREFIX__-chat-placeholder',
  imports: [SaButton, SaTooltip],
  template: `
    @if (shown()) {
      <div class="chat" [style]="colors()">
        <sa-button class="chat-toggle" rounded="full" size="large" styleClass="chat-fab" iconSize="24" icon="MessageCircle" ariaLabel="Abrir el chat" saTooltip="Chatea con nosotros" (onClick)="pressed.emit()" />
      </div>
    }
  `,
  styleUrl: '../../shared/store-sections/chat/store-chat.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ChatPlaceholder {
  private readonly store = inject(StorefrontService);
  readonly pressed = output<void>();
  protected readonly shown = computed(() => !!storeChat(this.store.design().sections));
  protected readonly colors = computed(() => bothModeVariables(this.store.look()));
}
