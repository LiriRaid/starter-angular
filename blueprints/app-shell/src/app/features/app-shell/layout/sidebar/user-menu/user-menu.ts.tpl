import { ChangeDetectionStrategy, Component, ViewEncapsulation, computed, inject, input, signal, viewChild } from '@angular/core';
import { Router } from '@angular/router';

import { SaAvatar, SaButton, SaIcon, SaPopover } from '@shared/components';
import { SessionService } from '@core/session/session.service';
import { SessionsDialogService } from '@shared/sessions/sessions-dialog.service';
import { UserStatusMenu } from './user-status';
import { AlertService } from '@shared/services/alert.service';
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';

@Component({
  selector: '__PREFIX__-user-menu',
  standalone: true,
  imports: [SaNativeButton, SaAvatar, SaButton, SaIcon, SaPopover],
  templateUrl: './user-menu.html',
  styleUrl: './user-menu.css',
  encapsulation: ViewEncapsulation.None,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class UserMenu {
  readonly expanded = input(true);
  /** Dónde se abre el menú: la barra lateral está abajo de la pantalla y la cabecera (disposiciones compactas) arriba. */
  readonly position = input<'top' | 'bottom'>('top');

  private readonly sessionsDialog = inject(SessionsDialogService);
  private readonly alerts = inject(AlertService);
  private readonly router = inject(Router);

  private readonly popoverRef = viewChild(SaPopover);

  readonly session = inject(SessionService);
  readonly version = '1.0';
  readonly logoutError = signal('');

  readonly popoverOpen = computed(() => this.popoverRef()?.isOpen() ?? false);

  readonly userName = computed(() => this.session.user()?.name ?? 'Cuenta');
  readonly userRole = computed(
    () =>
      this.session
        .roles()
        .map((role) => role.name)
        .join(', ') || 'Sin rol',
  );
  readonly userEmail = computed(() => this.session.user()?.email ?? '');
  readonly userAvatar = computed(() => this.session.user()?.avatarUrl ?? null);
  readonly userInitials = computed(() => {
    const parts = this.userName().trim().split(/\s+/).filter(Boolean);
    if (parts.length === 0) return '?';
    if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase();
    return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  });

  openSessions(): void {
    this.popoverRef()?.hide();
    this.sessionsDialog.open();
  }

  /** Las preferencias de diseño son una página, no un drawer. */
  openPreferences(): void {
    this.popoverRef()?.hide();
    void this.router.navigateByUrl('/preference-design');
  }

  async signOut(): Promise<void> {
    this.logoutError.set('');
    if (await this.session.signOut()) {
      this.popoverRef()?.hide();
      this.alerts.showSuccess('Sesión cerrada', 'Saliste de la administración.');
      await this.router.navigateByUrl('/login', { replaceUrl: true });
    } else {
      this.logoutError.set('No se pudo cerrar sesión. Inténtalo de nuevo.');
      this.alerts.showError('No se cerró la sesión', 'Inténtalo de nuevo.');
    }
  }

  readonly statusMenu = new UserStatusMenu(
    () => this.popoverRef(),
    () => this.popoverOpen(),
  );
}
