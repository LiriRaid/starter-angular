import { ChangeDetectionStrategy, Component, afterNextRender, computed, effect, inject, signal } from '@angular/core';
import { Router } from '@angular/router';

import { AccountService, RETURN_KEY } from '@shared/account/account.service';
import { InMemoryAccountService } from '@shared/account/in-memory-account.service';
import { SITE_NAME } from '@shared/storefront/store-site';
import { clearSiteData } from '@shared/account/clear-site-data';
import { SaButton } from '@shared/components';
import { AlertService } from '@shared/services/alert.service';
import { StoreSignIn } from '@shared/store-sections/store-sign-in';
import { StoreShell } from '@shared/store-shell/store-shell';

const EMAIL = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;
/** A dónde se puede volver después de entrar: solo rutas propias. */
const RETURNS = ['/shopping-cart/checkout', '/orders'];

/** Entrar con Google o con un código al correo. Ya dentro, se pasa al perfil (o a donde se iba). */
@Component({
  selector: '__PREFIX__-sign-in',
  imports: [StoreShell, SaButton, StoreSignIn],
  template: `
    <__PREFIX__-store-shell [fit]="true" [centered]="true">
      <div class="account-page is-entry">
        <h1 class="store-heading">Tu cuenta</h1>
        @if (!account.customer() || askName()) {
          @if (sample) {
            <p class="account-sample text-caption-1-regular" role="note">Modo de ejemplo: cualquier correo recibe un código y cualquier código entra. Conecta tu autenticación en <code>shared/account</code>.</p>
          }
          <__PREFIX__-store-sign-in [askName]="askName()" (named)="saveName($event)" [busy]="busy()" [sentTo]="sentTo()" (google)="google()" (requestCode)="requestCode($event)" (verifyCode)="verifyCode($event)" (otherEmail)="otherEmail()" />
          <div class="account-clear text-caption-1-regular">
            <sa-button [label]="'Borrar datos de ' + brand" variant="text" size="small" styleClass="account-clear__button w-full justify-center" [disabled]="busy()" (onClick)="clearData()" />
            <p class="account-muted">Si algo se ve raro, limpia lo que la tienda guarda en tu navegador. No cierra Google y tu carrito se queda.</p>
            @if (cleared()) {
              <p role="status" data-cleared>Listo: se borraron los datos de la tienda en este navegador.</p>
            }
          </div>
        } @else {
          <p role="status" class="account-muted">Entrando…</p>
        }
        <p class="account-error" role="alert">{{ error() }}</p>
      </div>
    </__PREFIX__-store-shell>
  `,
  styleUrl: './account.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SignIn {
  protected readonly account = inject(AccountService);
  protected readonly brand = SITE_NAME;
  /** La cuenta de ejemplo: la página lo dice, para que nadie crea que entró de verdad. */
  protected readonly sample = this.account instanceof InMemoryAccountService;
  private readonly alerts = inject(AlertService);
  private readonly router = inject(Router);
  /** El correo al que se mandó el código; vacío mientras no se ha pedido. */
  protected readonly sentTo = signal('');
  protected readonly busy = signal(false);
  protected readonly error = signal('');
  protected readonly cleared = signal(false);
  /** Dentro, pero sin nombre: falta solo eso. */
  protected readonly askName = computed(() => this.account.customer()?.name === '');

  constructor() {
    // La sesión guardada se lee después de hidratar: el servidor no la conoce.
    afterNextRender(() => void this.account.start());
    effect(() => {
      const customer = this.account.customer();
      if (customer?.name) void this.router.navigateByUrl(this.destination(), { replaceUrl: true });
    });
  }

  /** Quien entró para confirmar un pedido vuelve a él, también después de pasar por Google. */
  private destination(): string {
    try {
      const back = sessionStorage.getItem(RETURN_KEY) ?? '';
      sessionStorage.removeItem(RETURN_KEY);
      return RETURNS.includes(back) ? back : '/profile';
    } catch {
      return '/profile';
    }
  }

  protected async requestCode(written: string): Promise<void> {
    const email = written.trim();
    if (!EMAIL.test(email)) {
      this.error.set('Escribe un correo válido.');
      this.alerts.showWarning('Revisa el correo', this.error());
      return;
    }
    await this.run(async () => {
      await this.account.requestCode(email);
      this.sentTo.set(email);
      this.alerts.showSuccess('Código enviado', `Revisa ${email}.`);
    });
  }

  protected async verifyCode(code: string): Promise<void> {
    if (!code.trim()) {
      this.error.set('Escribe el código que te llegó.');
      this.alerts.showWarning('Falta el código', this.error());
      return;
    }
    await this.run(async () => {
      await this.account.verifyCode(this.sentTo(), code);
      this.alerts.showSuccess('Entraste a tu cuenta', 'Ya puedes confirmar tus pedidos.');
    });
  }

  protected async saveName(name: string): Promise<void> {
    if (name.length < 2) {
      this.error.set('Escribe tu nombre.');
      this.alerts.showWarning('Falta tu nombre', this.error());
      return;
    }
    await this.run(() => this.account.saveName(name));
  }

  protected google(): Promise<void> {
    return this.run(() => this.account.signInWithGoogle());
  }

  protected otherEmail(): void {
    this.sentTo.set('');
    this.error.set('');
  }

  protected async clearData(): Promise<void> {
    this.cleared.set(false);
    await this.run(async () => {
      await clearSiteData();
      this.cleared.set(true);
      this.alerts.showSuccess('Datos borrados', 'Tu carrito se quedó.');
    });
  }

  private async run(action: () => Promise<void>): Promise<void> {
    if (this.busy()) return;
    this.busy.set(true);
    this.error.set('');
    try {
      await action();
    } catch (error) {
      this.error.set(error instanceof Error ? error.message : 'No se pudo completar.');
      this.alerts.showError('No se pudo completar', this.error());
    } finally {
      this.busy.set(false);
    }
  }
}
