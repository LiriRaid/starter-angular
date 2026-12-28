import { Injectable, signal } from '@angular/core';

/** Abre «Mis sesiones» desde donde haga falta: el menú de usuario o el aviso de una entrada nueva. */
@Injectable({ providedIn: 'root' })
export class SessionsDialogService {
  readonly visible = signal(false);

  open(): void {
    this.visible.set(true);
  }
}
