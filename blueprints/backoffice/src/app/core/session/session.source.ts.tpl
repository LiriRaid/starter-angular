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
  /** Cuántas filas tenía cada lista la última vez, para dibujar el skeleton del tamaño justo (opcional). */
  readonly skeletonHints?: unknown;
}

/** `replaced`: otro dispositivo se quedó con la sesión. `pending`: hay otra abierta y la persona debe decidir. */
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

/** Otra sesión abierta de la misma persona, para que decida si la cierra. */
export interface OpenSession {
  readonly device: string;
  readonly mobile: boolean;
  readonly openedAt: string;
}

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
  /** Las otras sesiones abiertas, cuando `current` contestó `pending`; `null` si ya no hay nada que decidir. */
  abstract openSessions(): Promise<readonly OpenSession[] | null>;
  /** Cierra la otra sesión y se queda con esta. */
  abstract takeOver(): Promise<SessionAnswer>;
  abstract signOut(): Promise<boolean>;
}
