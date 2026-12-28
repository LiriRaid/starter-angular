import { ChangeDetectionStrategy, Component, DestroyRef, effect, inject, signal, untracked } from '@angular/core';

import { SessionService } from '@core/session/session.service';
import { SaButton, SaIcon, SaModal } from '@shared/components';
import { SaChip, STATE_COLORS } from '@shared/components/sa-chip/sa-chip';
import { AlertService } from '@shared/services';
import { openedAgo, type OpenSession } from './open-session';
import { SessionsDialogService } from './sessions-dialog.service';

/** «Mis sesiones»: los equipos con el panel abierto y cómo sacar cualquiera de los otros. */
@Component({
  selector: '__PREFIX__-sessions-dialog',
  imports: [SaButton, SaChip, SaIcon, SaModal],
  template: `
    <sa-modal [(visible)]="dialog.visible" title="Mis sesiones" titleIcon="ShieldCheck" width="min(32rem, calc(100vw - 2rem))" [draggable]="false" [resizable]="false">
      <div class="flex min-w-0 flex-col gap-3">
        <p class="text-caption-1-regular text-(--app-text-muted)">Puedes tener el panel abierto en hasta 3 equipos.</p>
        @if (error()) {
          <div class="flex flex-wrap items-center gap-3 text-(--app-error-color)" role="alert">
            <span class="text-caption-1-regular">{{ error() }}</span>
            <sa-button size="xsmall" variant="outlined" label="Reintentar" (onClick)="load()" />
          </div>
        }
        @if (sessions(); as list) {
          <ul class="flex flex-col gap-2">
            @for (open of list; track open.id) {
              <li class="flex flex-wrap items-center gap-3 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-3 text-(--app-text-color)">
                <sa-icon [name]="open.mobile ? 'Smartphone' : 'Monitor'" size="22" />
                <div class="min-w-0 flex-1">
                  <p class="text-body-2-bold wrap-break-word">{{ open.device }}</p>
                  <p class="text-caption-1-regular text-(--app-text-muted)">Abierta {{ ago(open.openedAt) }}</p>
                </div>
                @if (open.current) {
                  <sa-chip icon="CircleCheck" [color]="state.active">Este equipo</sa-chip>
                } @else {
                  <sa-button size="xsmall" variant="outlined" severity="danger" label="Cerrar" [ariaLabel]="'Cerrar sesión en ' + open.device" [loading]="closing() === open.id" [disabled]="closing() !== ''" (onClick)="close(open)" />
                }
              </li>
            }
          </ul>
        } @else if (!error()) {
          <p class="text-caption-1-regular text-(--app-text-muted)" role="status">Cargando tus sesiones…</p>
        }
      </div>
    </sa-modal>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SessionsDialog {
  protected readonly dialog = inject(SessionsDialogService);
  private readonly alerts = inject(AlertService);
  private readonly session = inject(SessionService);
  protected readonly state = STATE_COLORS;
  protected readonly ago = openedAgo;
  /** `null` mientras no se han leído. */
  protected readonly sessions = signal<readonly OpenSession[] | null>(null);
  protected readonly error = signal('');
  /** La que se está cerrando. */
  protected readonly closing = signal('');

  constructor() {
    // Al salir del panel se cierra: el servicio sigue vivo y, sin esto, reaparecería al volver a entrar.
    inject(DestroyRef).onDestroy(() => this.dialog.visible.set(false));
    // Se leen cada vez que se abre: otra pudo entrar o cerrarse desde la última.
    effect(() => {
      if (!this.dialog.visible()) return;
      untracked(() => {
        this.sessions.set(null);
        void this.load();
      });
    });
  }

  protected async load(): Promise<void> {
    this.error.set('');
    try {
      this.sessions.set(await this.session.mySessions());
    } catch (failure) {
      this.error.set((failure as Error).message);
    }
  }

  protected async close(open: OpenSession): Promise<void> {
    if (this.closing()) return;
    this.closing.set(open.id);
    try {
      await this.session.closeSession(open.id);
      this.alerts.showSuccess('Sesión cerrada', open.device);
    } catch (failure) {
      this.alerts.showError('No se cerró la sesión', (failure as Error).message);
    }
    await this.load();
    this.closing.set('');
  }
}
