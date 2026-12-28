import { DestroyRef, Injectable, inject, signal } from '@angular/core';

import { SESSION_LOST } from '@core/http/api-request';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { SessionSource, type Credentials, type SessionAnswer, type SessionUser } from './session.source';

/**
 * Quién entró y qué puede hacer. Habla con el puerto `SessionSource` (por defecto, la sesión de ejemplo); el guard, el
 * login, el menú de usuario y las pantallas leen de aquí. Lo que se oculta aquí es comodidad: cada dato lo sigue
 * comprobando tu servidor.
 */
@Injectable({ providedIn: 'root' })
export class SessionService {
  private readonly source = inject(SessionSource);
  private readonly skeleton = inject(SkeletonHintsStore);

  private readonly active = signal(false);
  readonly signedIn = this.active.asReadonly();
  private readonly profile = signal<SessionUser | null>(null);
  readonly user = this.profile.asReadonly();
  private readonly assignedRoles = signal<readonly { id: string; name: string }[]>([]);
  readonly roles = this.assignedRoles.asReadonly();
  private readonly grantedPermissions = signal<readonly string[]>([]);
  readonly permissions = this.grantedPermissions.asReadonly();
  readonly signingOut = signal(false);

  /** Otro dispositivo se quedó con la sesión, o hay otra abierta esperando decisión: el login lo explica. */
  private problem: SessionAnswer['problem'] = null;
  private revision = 0;
  private early: Promise<boolean> | null = null;
  private readonly reviews = new WeakMap<object, Promise<boolean>>();

  constructor() {
    if (typeof window === 'undefined') return;
    const lost = (): void => void this.check();
    window.addEventListener(SESSION_LOST, lost);
    inject(DestroyRef).onDestroy(() => window.removeEventListener(SESSION_LOST, lost));
  }

  hasPermission(permission: string): boolean {
    return this.active() && this.grantedPermissions().includes(permission);
  }

  loginUrl(): string {
    return this.problem === 'replaced' ? '/login?error=replaced' : this.problem === 'pending' ? '/login?session=pending' : '/login';
  }

  /** Pide la sesión al arrancar: la primera pantalla la usa en vez de pedirla después. */
  start(): void {
    this.early ??= this.check();
  }

  /** Una navegación pasa por el guard una vez por cada ruta que activa: todas comparten la misma revisión. */
  checkFor(navigation: object | null): Promise<boolean> {
    let review = navigation ? this.reviews.get(navigation) : undefined;
    if (!review) {
      review = this.early ?? this.check();
      this.early = null;
      if (navigation) this.reviews.set(navigation, review);
    }
    return review;
  }

  async check(): Promise<boolean> {
    if (this.signingOut()) return false;
    const revision = this.revision;
    try {
      const answer = await this.source.current(!this.skeleton.known());
      if (revision !== this.revision) return false;
      this.apply(answer);
    } catch {
      // Un fallo de red o del servidor no quita un acceso ya confirmado.
      if (revision !== this.revision) return false;
    }
    return this.active();
  }

  async signIn(credentials: Credentials): Promise<boolean> {
    this.revision++;
    this.apply(await this.source.signIn(credentials));
    return this.active();
  }

  async signInWithGoogle(): Promise<boolean> {
    this.revision++;
    const answer = await this.source.signInWithGoogle();
    if (answer) this.apply(answer);
    return this.active();
  }

  async takeOver(close?: string): Promise<boolean> {
    this.revision++;
    this.apply(await this.source.takeOver(close));
    return this.active();
  }

  /** Las sesiones que ocupan sitio; `null` si no queda nada que decidir. */
  openSessions() {
    return this.source.openSessions();
  }

  /** Todas las sesiones de esta persona, para «Mis sesiones». */
  mySessions() {
    return this.source.sessions();
  }

  closeSession(id: string): Promise<void> {
    return this.source.closeSession(id);
  }

  async signOut(): Promise<boolean> {
    if (this.signingOut()) return false;
    this.signingOut.set(true);
    this.revision++;
    try {
      if (!(await this.source.signOut())) return false;
      this.apply({ state: null, problem: null });
      return true;
    } catch {
      return false;
    } finally {
      this.signingOut.set(false);
    }
  }

  private apply({ state, problem }: SessionAnswer): void {
    this.problem = state ? null : problem;
    if (!state) this.skeleton.clear();
    else if (state.skeletonHints !== undefined) this.skeleton.set(state.skeletonHints);
    this.active.set(state !== null);
    this.profile.set(state?.user ?? null);
    this.assignedRoles.set(state?.roles ?? []);
    this.grantedPermissions.set(state?.permissions ?? []);
  }
}
