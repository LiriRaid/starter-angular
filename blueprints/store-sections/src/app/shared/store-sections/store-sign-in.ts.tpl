import { ChangeDetectionStrategy, Component, input, output, signal } from '@angular/core';

import { SaButton, SaInput } from '@shared/components';
import { SaNativeButton } from '../components/sa-button/sa-native-button';

/**
 * Entrar a la cuenta: Google o un código al correo. Solo dibuja y avisa; la tienda pone la sesión y la vista previa del
 * backoffice enseña la misma pantalla sin ella.
 */
@Component({
  selector: '__PREFIX__-store-sign-in',
  imports: [SaNativeButton, SaButton, SaInput],
  template: `
    <div class="store-sign-in">
      @if (askName()) {
        <p class="store-sign-in-muted">Ya casi. ¿Cómo te llamas? Así sabemos a nombre de quién va tu pedido.</p>
        <form novalidate (submit)="giveName($event)">
          <sa-input inputId="account-name" label="Nombre y apellido" variant="on" autocomplete="name" [maxlength]="80" [value]="name()" (valueChange)="name.set($event)" />
          <sa-button type="submit" label="Continuar" variant="outlined" size="high" trailingIcon="ArrowRight" trailingIconSize="17" styleClass="w-full" labelClass="flex-1 text-center" [loading]="busy()" />
        </form>
      } @else {
      <p class="store-sign-in-muted">Entra para hacer pedidos y seguirlos. Si es tu primera vez, la cuenta se crea sola.</p>
      <sa-button label="Continuar con Google" variant="outlined" size="high" trailingIcon="ArrowRight" trailingIconSize="17" styleClass="w-full" labelClass="flex-1 text-center" [disabled]="busy()" (onClick)="google.emit()">
        <img src="/assets/svg/google.svg" alt="" width="21" height="21" class="shrink-0" />
      </sa-button>
      <p class="store-sign-in-muted store-sign-in-or">o con tu correo</p>

      <form novalidate (submit)="submit($event)">
        @if (!sentTo()) {
          <sa-input inputId="account-email" label="Correo electrónico" variant="on" type="email" autocomplete="email" inputmode="email" [value]="email()" (valueChange)="email.set($event)" />
        } @else {
          <p>Te enviamos un código a <strong>{{ sentTo() }}</strong>. Puede tardar un minuto.</p>
          <sa-input inputId="account-code" label="Código" variant="on" inputmode="numeric" autocomplete="one-time-code" [maxlength]="10" [value]="code()" (valueChange)="code.set($event)" />
        }
        <sa-button type="submit" [label]="sentTo() ? 'Entrar' : 'Enviarme un código'" variant="outlined" size="high" icon="Mail" iconSize="21" trailingIcon="ArrowRight" trailingIconSize="17" styleClass="w-full" labelClass="flex-1 text-center" [loading]="busy()" />
        @if (sentTo()) {
          <button sa-button type="button" class="store-sign-in-link" (click)="restart()">Usar otro correo</button>
        }
      </form>
      }
    </div>
  `,
  styles: `
    .store-sign-in {
      display: flex;
      flex-direction: column;
      gap: 0.75rem;
      padding: 1.5rem;
      border: 1px solid var(--store-border);
      border-radius: 1rem;
      background: var(--store-card);
    }

    /* La forma del «Continuar con Google» del admin, con los colores de la tienda. */
    .store-sign-in sa-button ::ng-deep .sa-btn.sa-btn-outlined {
      gap: 0.75rem;
      padding-inline: 0.875rem;
      border-color: var(--store-border);
      color: var(--store-text);
      background: transparent;
      font-size: var(--font-size-caption-1);
      font-weight: 700;
    }

    .store-sign-in sa-button ::ng-deep .sa-btn.sa-btn-outlined:not(:disabled):hover {
      border-color: var(--store-control-border);
      color: var(--store-text);
      background: color-mix(in srgb, var(--store-primary) 16%, transparent);
    }

    .store-sign-in sa-button ::ng-deep .sa-btn:focus-visible {
      outline: 2px solid var(--store-control-border);
      outline-offset: 2px;
    }

    .store-sign-in-muted {
      color: var(--store-muted);
    }

    .store-sign-in-or {
      text-align: center;
    }

    .store-sign-in form {
      display: flex;
      flex-direction: column;
      gap: 0.5rem;
    }

    .store-sign-in-link:focus-visible {
      outline: 2px solid var(--store-control-border);
      outline-offset: 2px;
    }

    .store-sign-in-link {
      align-self: center;
      padding: 0.5rem;
      color: var(--store-muted);
      text-decoration: underline;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreSignIn {
  readonly busy = input(false);
  /** El correo al que se mandó el código; vacío mientras no se ha pedido. */
  readonly sentTo = input('');
  /** La cuenta entró sin nombre (con código por correo): se pide antes de seguir. */
  readonly askName = input(false);
  readonly named = output<string>();
  protected readonly name = signal('');
  readonly google = output<void>();
  readonly requestCode = output<string>();
  readonly verifyCode = output<string>();
  readonly otherEmail = output<void>();

  protected readonly email = signal('');
  protected readonly code = signal('');

  protected submit(event: Event): void {
    event.preventDefault();
    if (this.sentTo()) this.verifyCode.emit(this.code());
    else this.requestCode.emit(this.email());
  }

  protected giveName(event: Event): void {
    event.preventDefault();
    this.named.emit(this.name().trim());
  }

  protected restart(): void {
    this.code.set('');
    this.otherEmail.emit();
  }
}
