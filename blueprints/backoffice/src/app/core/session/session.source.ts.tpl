export interface SessionUser {
  readonly id: string;
  readonly name: string;
  readonly email: string;
  readonly avatarUrl: string | null;
}

/** Lo que el servidor dice de quien entró: quién es, sus roles y lo que puede hacer. */
export interface SessionState {
  readonly user: SessionUser;
  readonly roles: readonly { readonly id: string; readonly name: string }[];
  /** Los códigos de permiso (`orders.manage`, `users.manage`…): la interfaz se adapta, el servidor decide. */
  readonly permissions: readonly string[];
  /** Para que el skeleton mida lo que va a llegar (opcional): por pantalla, filas y formas, nunca datos. Ver `sample-skeleton-hints.ts`. */
  readonly skeletonHints?: unknown;
}

/** `replaced`: la sesión se cerró desde otro dispositivo. `pending`: no queda sitio y la persona debe elegir cuál cerrar. */
export type SessionProblem = 'replaced' | 'pending' | null;

export interface SessionAnswer {
  readonly state: SessionState | null;
  readonly problem: SessionProblem;
}

export interface Credentials {
  readonly email: string;
  readonly password: string;
  readonly remember: boolean;
}

/** Una sesión abierta del panel, como la cuenta tu API. */
export interface OpenSession {
  readonly id: string;
  readonly device: string;
  readonly mobile: boolean;
  readonly openedAt: string;
  /** La de este equipo. */
  readonly current?: boolean;
}

/** Lo que se contesta al cerrar una sesión cuando la lista cambió mientras se elegía. */
export const SESSIONS_CHANGED = 'Las sesiones cambiaron. Elige otra vez.';

/**
 * De dónde sale la sesión: el puerto de autenticación de la app. Por defecto es `InMemorySessionSource` (en
 * `provideSampleData()`), que entra con un usuario de ejemplo con todos los permisos. Para conectar tu backend, escribe
 * tu versión (o completa `HttpSessionSource`) y dala en `app.config.ts`: `{ provide: SessionSource, useClass: HttpSessionSource }`.
 */
export abstract class SessionSource {
  /** La sesión actual; `hints` pide además las pistas del skeleton (solo la primera vez). */
  abstract current(hints: boolean): Promise<SessionAnswer>;
  /** Entrar con correo y contraseña. Un error con mensaje se muestra tal cual en el login. */
  abstract signIn(credentials: Credentials): Promise<SessionAnswer>;
  /** Entrar con Google: normalmente redirige al proveedor y vuelve a la app ya con la sesión. */
  abstract signInWithGoogle(): Promise<SessionAnswer | void>;
  /** Las sesiones que ocupan sitio, cuando `current` contestó `pending`; `null` si ya no hay nada que decidir. */
  abstract openSessions(): Promise<readonly OpenSession[] | null>;
  /** Cierra la sesión `close` (si hace falta cerrar una) y entra en este equipo. */
  abstract takeOver(close?: string): Promise<SessionAnswer>;
  /** «Mis sesiones»: todas las de esta persona, la de este equipo marcada con `current`. */
  abstract sessions(): Promise<readonly OpenSession[]>;
  abstract closeSession(id: string): Promise<void>;
  abstract signOut(): Promise<boolean>;
}
