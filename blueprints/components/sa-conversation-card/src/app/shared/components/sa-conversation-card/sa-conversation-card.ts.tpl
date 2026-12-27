import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, computed, input, output } from '@angular/core';

import { avatarColor, initials } from '@shared/utils/contact-face';
import { SaAvatar } from '../sa-avatar/sa-avatar';
import { SaIcon } from '../sa-icon/sa-icon';

/**
 * Una conversación en una lista: quién es (iniciales y el canal en la esquina), lo último que se dijo y en qué estado
 * quedó. Con `loading` es su propia fila de skeleton, dentro de una `saSkeletonRegion`.
 */
@Component({
  selector: 'sa-conversation-card',
  imports: [DatePipe, SaAvatar, SaIcon],
  template: `
    <button type="button" class="conversation-card" [class.is-active]="active()" [class.is-unread]="unread() > 0" [attr.aria-current]="active() ? 'true' : null" [tabindex]="loading() ? -1 : 0" data-sk-row (click)="choose.emit()">
      <span class="conversation-face">
        <span class="conversation-avatar" data-sk-dynamic data-sk-box>
          <sa-avatar shape="rounded" [size]="44" [imageUrl]="photo() ?? null" [alt]="name()" [label]="initials(name())" [background]="color(name())" />
        </span>
        <span class="conversation-badge" [class.is-mail]="channel() === 'mail'" role="img" [attr.aria-label]="channel() === 'mail' ? 'Correo' : 'Chat web'">
          <sa-icon [name]="channel() === 'mail' ? 'Mail' : 'MessagesSquare'" size="10" />
        </span>
      </span>
      <span class="conversation-text">
        <span class="conversation-line">
          <span class="conversation-name text-caption-1-bold" data-sk-dynamic>{{ name() }}</span>
          <time class="conversation-time text-caption-2-regular" data-sk-dynamic>{{ at() ? (at() | date: (today() ? 'h:mm a' : 'd/M')) : '00:00 a. m.' }}</time>
        </span>
        <span class="conversation-line">
          <span class="conversation-preview text-caption-2-regular" data-sk-dynamic>
            @if (prefix()) {
              <span class="conversation-prefix">{{ prefix() }}:</span>
            }
            {{ preview() }}
          </span>
          @if (unread()) {
            <span class="conversation-unread text-caption-2-bold" data-sk-dynamic data-sk-box="pill" [attr.aria-label]="unread() + ' sin leer'">{{ unread() }}</span>
          }
        </span>
        <span class="conversation-meta text-caption-2-regular">
          <span class="conversation-code" data-sk-dynamic>{{ meta() }}</span>
          @if (status()) {
            <!-- La barra del skeleton y el punto del estado usan el mismo pseudoelemento: cada uno en su caja. -->
            <span class="conversation-state" data-sk-dynamic><span class="conversation-status" [class.is-waiting]="waiting()" [attr.data-tone]="tone() || null">{{ status() }}</span></span>
          }
        </span>
      </span>
    </button>
  `,
  styleUrl: './sa-conversation-card.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SaConversationCard {
  readonly name = input.required<string>();
  /** La foto de su perfil; sin ella, sus iniciales. */
  readonly photo = input<string | null | undefined>(null);
  /** El estado de un chat, para su color. */
  readonly tone = input<'open' | 'pending' | 'resolved' | ''>('');
  readonly at = input('');
  readonly preview = input('');
  /** Quién dijo lo último, si fuimos nosotros. */
  readonly prefix = input('');
  readonly channel = input<'chat' | 'mail'>('chat');
  /** La línea de abajo: el canal o el asunto. */
  readonly meta = input('');
  readonly status = input('');
  readonly waiting = input(false);
  readonly unread = input(0);
  readonly active = input(false);
  readonly loading = input(false);
  readonly choose = output();

  protected readonly initials = initials;

  protected readonly color = avatarColor;
  protected readonly today = computed(() => new Date(this.at()).toDateString() === new Date().toDateString());
}
