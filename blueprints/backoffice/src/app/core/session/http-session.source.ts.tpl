import { Injectable } from '@angular/core';
import { apiRequest } from '@core/http/api-request';
import { SESSIONS_CHANGED, SessionSource, type Credentials, type OpenSession, type SessionAnswer, type SessionState } from './session.source';

const MESSAGES: Readonly<Record<string, string>> = {
  INVALID_CREDENTIALS: 'El correo o la contraseña no coinciden.',
  FORBIDDEN: 'Tu cuenta no tiene acceso a este panel.',
};

/**
 * La sesión contra tu API, con una cookie `httpOnly` que pone el servidor. Endpoints que espera (cámbialos por los
 * tuyos): `GET /api/auth/session` → `{ user, roles, permissions }` (401 sin sesión, 409 `SESSION_REPLACED` o
 * `SESSION_PENDING`); `POST /api/auth/login`; `GET /api/auth/google` (redirige al proveedor y vuelve con la cookie);
 * `GET /api/auth/pending`; `POST /api/auth/takeover` (`{ close }`, y 409 si la lista cambió); `GET /api/sessions` y
 * `DELETE /api/sessions` (`{ id }`); `POST /api/auth/logout`. Con Supabase, Firebase o Auth0, llama
 * aquí a su SDK y devuelve lo mismo.
 */
@Injectable()
export class HttpSessionSource extends SessionSource {
  override async current(hints: boolean): Promise<SessionAnswer> {
    // `fetch` y no `apiFetch`: aquí un 401 es la respuesta, y avisar de una sesión perdida volvería a preguntar sin fin.
    const response = await fetch(hints ? '/api/auth/session?hints=1' : '/api/auth/session', { credentials: 'same-origin', cache: 'no-store', signal: AbortSignal.timeout(10000) });
    if (response.ok) return { state: (await response.json()) as SessionState, problem: null };
    // Un fallo de red o un 5xx no es un «no»: la sesión conserva el acceso que ya tenía.
    if (response.status >= 500) throw new Error('El servidor no contestó.');
    const code = ((await response.json().catch(() => null)) as { error?: { code?: string } } | null)?.error?.code;
    return { state: null, problem: code === 'SESSION_REPLACED' ? 'replaced' : code === 'SESSION_PENDING' ? 'pending' : null };
  }

  override signIn(credentials: Credentials): Promise<SessionAnswer> {
    return apiRequest<SessionState>('/api/auth/login', { method: 'POST', body: credentials, messages: MESSAGES }).then((state) => ({ state, problem: null }));
  }

  override async signInWithGoogle(): Promise<void> {
    window.location.assign('/api/auth/google');
  }

  override async openSessions(): Promise<readonly OpenSession[] | null> {
    return (await apiRequest<{ sessions: readonly OpenSession[] | null }>('/api/auth/pending', { messages: (status) => (status === 401 ? 'La sesión venció. Vuelve a entrar.' : 'No se pudo revisar tus sesiones. Vuelve a entrar.') })).sessions;
  }

  override async takeOver(close?: string): Promise<SessionAnswer> {
    const failed = close ? 'No se pudo cerrar la otra sesión. Inténtalo de nuevo.' : 'No se pudo entrar. Vuelve a entrar.';
    await apiRequest('/api/auth/takeover', { method: 'POST', ...(close && { body: { close } }), messages: (status) => (status === 401 ? 'La sesión venció. Vuelve a entrar.' : status === 409 ? SESSIONS_CHANGED : failed) });
    return this.current(false);
  }

  override async sessions(): Promise<readonly OpenSession[]> {
    return (await apiRequest<{ sessions: readonly OpenSession[] }>('/api/sessions', { messages: () => 'No se pudieron leer tus sesiones.' })).sessions;
  }

  override async closeSession(id: string): Promise<void> {
    await apiRequest('/api/sessions', { method: 'DELETE', body: { id }, messages: (status) => (status === 409 ? 'Esa sesión ya estaba cerrada.' : 'No se pudo cerrar la sesión.') });
  }

  override async signOut(): Promise<boolean> {
    const response = await fetch('/api/auth/logout', { method: 'POST', credentials: 'same-origin', cache: 'no-store', signal: AbortSignal.timeout(10000) }).catch(() => null);
    return response?.ok ?? false;
  }
}
