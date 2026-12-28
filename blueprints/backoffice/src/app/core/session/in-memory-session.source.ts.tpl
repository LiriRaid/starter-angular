import { Injectable } from '@angular/core';
import { SessionSource, type Credentials, type OpenSession, type SessionAnswer, type SessionState } from './session.source';
import { SAMPLE_PERMISSION_CODES } from './sample-permissions';

/** La marca de «entró» de la sesión de ejemplo, para que recargar la página no saque a nadie. */
const KEY = '__PROJECT_NAME__:sample-session';

const SAMPLE: SessionState = {
  user: { id: 'u-admin', name: 'Administrador de ejemplo', email: 'admin@ejemplo.com', avatarUrl: null },
  roles: [{ id: 'r-admin', name: 'Administrador' }],
  permissions: SAMPLE_PERMISSION_CODES,
};

const wait = (ms = 250): Promise<void> => new Promise((resolve) => setTimeout(resolve, ms));

/**
 * La sesión de ejemplo, en el navegador: cualquier correo y contraseña entran como el administrador de ejemplo. Sirve
 * para ver la app completa antes de tener autenticación. No protege nada: reemplázala por tu `SessionSource`.
 */
@Injectable()
export class InMemorySessionSource extends SessionSource {
  /** Las pistas del skeleton que van con la sesión; las pone `provideSampleData()`. */
  hints: (() => Promise<object>) | null = null;

  private get signedIn(): boolean {
    return typeof sessionStorage !== 'undefined' && sessionStorage.getItem(KEY) === '1';
  }

  private set signedIn(value: boolean) {
    if (typeof sessionStorage === 'undefined') return;
    if (value) sessionStorage.setItem(KEY, '1');
    else sessionStorage.removeItem(KEY);
  }

  override async current(hints = false): Promise<SessionAnswer> {
    if (!this.signedIn) return { state: null, problem: null };
    return { state: hints ? await this.withHints(SAMPLE) : SAMPLE, problem: null };
  }

  override async signIn({ email, password }: Credentials): Promise<SessionAnswer> {
    await wait();
    if (!email.trim() || !password) throw new Error('Escribe tu correo y tu contraseña.');
    this.signedIn = true;
    return { state: await this.withHints({ ...SAMPLE, user: { ...SAMPLE.user, email: email.trim() } }), problem: null };
  }

  override async signInWithGoogle(): Promise<SessionAnswer> {
    await wait();
    this.signedIn = true;
    return { state: await this.withHints(SAMPLE), problem: null };
  }

  private async withHints(state: SessionState): Promise<SessionState> {
    if (!this.hints) return state;
    // Sin pistas la pantalla carga igual, con sus filas de ejemplo: nunca dejan a nadie fuera.
    const skeletonHints = await this.hints().catch(() => undefined);
    return { ...state, skeletonHints };
  }

  override async openSessions(): Promise<readonly OpenSession[] | null> {
    return null;
  }

  override async takeOver(): Promise<SessionAnswer> {
    this.signedIn = true;
    return { state: await this.withHints(SAMPLE), problem: null };
  }

  /** La de este equipo y otra de ejemplo, que se puede cerrar. */
  private others: readonly OpenSession[] = [{ id: 's-phone', device: 'Chrome · Android', mobile: true, openedAt: new Date(Date.now() - 2 * 3_600_000).toISOString() }];
  private readonly openedAt = new Date().toISOString();

  override async sessions(): Promise<readonly OpenSession[]> {
    await wait();
    return [{ id: 's-current', device: 'Este navegador', mobile: false, openedAt: this.openedAt, current: true }, ...this.others];
  }

  override async closeSession(id: string): Promise<void> {
    await wait();
    this.others = this.others.filter((open) => open.id !== id);
  }

  override async signOut(): Promise<boolean> {
    this.signedIn = false;
    return true;
  }
}
