import { ChangeDetectionStrategy, Component, computed, inject, output, signal } from '@angular/core';
import { Router } from '@angular/router';
import { SessionService } from '@core/session/session.service';
import { SESSIONS_CHANGED } from '@core/session/session.source';
import { openedAgo, type OpenSession } from '@shared/sessions/open-session';
import { SaButton } from '@shared/components/sa-button/sa-button';
import { SaIcon } from '@shared/components/sa-icon/sa-icon';
import { SaModal } from '@shared/components/sa-modal/sa-modal';
import { AlertService } from '@shared/services/alert.service';

/** A dónde entra quien ya tiene sesión. */
const HOME = '/home';

/**
 * Al entrar con las 3 sesiones del panel ocupadas: se elige cuál cerrar. Cancelar las deja como estaban y no entra en este
 * equipo.
 */
@Component({
  selector: '__PREFIX__-session-takeover',
  imports: [SaButton, SaIcon, SaModal],
  templateUrl: './session-takeover.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SessionTakeover {
  /** Terminó sin entrar, con el aviso para la pantalla de inicio (vacío si fue la persona quien canceló). */
  readonly closed = output<string>();

  private readonly alerts = inject(AlertService);
  private readonly router = inject(Router);
  private readonly session = inject(SessionService);

  protected readonly sessions = signal<readonly OpenSession[]>([]);
  protected readonly visible = signal(false);
  protected readonly busy = signal(false);
  protected readonly error = signal('');
  /** La que se va a cerrar. */
  protected readonly chosen = signal('');
  protected readonly title = computed(() => `Ya tienes ${this.sessions().length} sesiones abiertas`);
  protected readonly ago = openedAgo;

  constructor() {
    void this.load();
  }

  private async load(): Promise<void> {
    try {
      const sessions = await this.session.openSessions();
      if (sessions === null) await this.router.navigateByUrl(HOME);
      // Mientras tanto se liberó sitio: no queda nada que preguntar, y si no se puede entrar lo dice la pantalla de inicio.
      else if (!sessions.length) await this.takeOver();
      else {
        this.sessions.set(sessions);
        this.visible.set(true);
      }
    } catch (error) {
      this.closed.emit((error as Error).message);
    }
  }

  protected async accept(): Promise<void> {
    if (this.busy() || !this.chosen()) return;
    this.busy.set(true);
    this.error.set('');
    try {
      await this.takeOver(this.chosen());
    } catch (error) {
      const { message } = error as Error;
      if (message === SESSIONS_CHANGED) {
        this.chosen.set('');
        await this.load();
      }
      this.error.set(message);
      this.alerts.showError('No se cerró la otra sesión', message);
    } finally {
      this.busy.set(false);
    }
  }

  private async takeOver(close?: string): Promise<void> {
    if (!(await this.session.takeOver(close))) throw new Error('No se pudo entrar. Vuelve a intentarlo.');
    this.alerts.showSuccess('Sesión activa aquí', close ? 'La que elegiste quedó cerrada.' : 'Ya puedes usar el panel.');
    await this.router.navigateByUrl(HOME);
  }

  protected async cancel(): Promise<void> {
    if (this.busy()) return;
    this.busy.set(true);
    const signedOut = await this.session.signOut();
    this.busy.set(false);
    // Si la sesión no se cerró sigue viva en este equipo: se queda a la vista (la X ya había ocultado el aviso).
    if (!signedOut) {
      this.error.set('No se pudo cancelar. Inténtalo de nuevo.');
      this.alerts.showError('No se pudo cancelar', 'Inténtalo de nuevo.');
      this.visible.set(true);
      return;
    }
    this.visible.set(false);
    await this.router.navigateByUrl('/login', { replaceUrl: true });
    this.closed.emit('');
  }
}
