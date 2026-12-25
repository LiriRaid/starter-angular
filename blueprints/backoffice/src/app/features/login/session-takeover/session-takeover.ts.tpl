import { ChangeDetectionStrategy, Component, computed, inject, output, signal } from '@angular/core';
import { Router } from '@angular/router';

import { SessionService } from '@core/session/session.service';
import type { OpenSession } from '@core/session/session.source';
import { SaButton, SaIcon, SaModal } from '@shared/components';
import { AlertService } from '@shared/services/alert.service';

/** Desde cuándo está abierta: «hace un momento», «hace 2 horas», «ayer». */
export function openedAgo(openedAt: string, now = Date.now()): string {
  const minutes = Math.floor((now - Date.parse(openedAt)) / 60_000);
  if (!(minutes >= 1)) return 'hace un momento';
  const relative = new Intl.RelativeTimeFormat('es', { numeric: 'auto' });
  if (minutes < 60) return relative.format(-minutes, 'minute');
  if (minutes < 1440) return relative.format(-Math.floor(minutes / 60), 'hour');
  return relative.format(-Math.floor(minutes / 1440), 'day');
}

/** A dónde entra quien ya tiene sesión. */
const HOME = '/home';

/**
 * Al entrar con otra sesión abierta. Solo puede haber una por persona: se pregunta antes de cerrar la otra, y cancelar
 * deja a la otra como estaba y no entra en este equipo.
 */
@Component({
  selector: '__PREFIX__-session-takeover',
  imports: [SaButton, SaIcon, SaModal],
  templateUrl: './session-takeover.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SessionTakeover {
  /** Terminó sin entrar, con el aviso para el login (vacío si fue la persona quien canceló). */
  readonly closed = output<string>();

  private readonly alerts = inject(AlertService);
  private readonly router = inject(Router);
  private readonly session = inject(SessionService);

  protected readonly sessions = signal<readonly OpenSession[]>([]);
  protected readonly visible = signal(false);
  protected readonly busy = signal(false);
  protected readonly error = signal('');
  protected readonly title = computed(() => (this.sessions().length === 1 ? 'Ya tienes una sesión abierta' : 'Ya tienes sesiones abiertas'));
  protected readonly ago = openedAgo;

  constructor() {
    void this.load();
  }

  private async load(): Promise<void> {
    try {
      const sessions = await this.session.openSessions();
      if (sessions === null) await this.router.navigateByUrl(HOME);
      // La otra se cerró mientras tanto: no queda nada que preguntar.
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
    if (this.busy()) return;
    this.busy.set(true);
    this.error.set('');
    try {
      await this.takeOver();
    } catch (error) {
      this.error.set((error as Error).message || 'No se pudo cerrar la otra sesión. Inténtalo de nuevo.');
      this.alerts.showError('No se cerró la otra sesión', this.error());
    } finally {
      this.busy.set(false);
    }
  }

  private async takeOver(): Promise<void> {
    if (!(await this.session.takeOver())) throw new Error('No se pudo entrar. Vuelve a intentarlo.');
    this.alerts.showSuccess('Sesión activa aquí', 'La otra quedó cerrada.');
    await this.router.navigateByUrl(HOME);
  }

  protected async cancel(): Promise<void> {
    if (this.busy()) return;
    this.busy.set(true);
    const signedOut = await this.session.signOut();
    this.busy.set(false);
    // Si la sesión no se cerró sigue viva en este equipo: se queda a la vista.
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
