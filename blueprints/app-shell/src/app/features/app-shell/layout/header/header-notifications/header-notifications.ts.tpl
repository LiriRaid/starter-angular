import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, effect, inject, untracked, viewChild } from '@angular/core';
import { RouterLink } from '@angular/router';

import { PendingService, noticeIcon, type PendingItem } from '@shared/inbox/pending.service';
import { SaIcon, SaPopover } from '@shared/components';
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';

/** La campana del encabezado: cuánto espera y, al abrirla, cada cosa con el camino hasta ella. */
@Component({
  selector: '__PREFIX__-header-notifications',
  imports: [SaNativeButton, DatePipe, RouterLink, SaIcon, SaPopover],
  templateUrl: './header-notifications.html',
  styleUrl: './header-notifications.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class HeaderNotifications {
  protected readonly pending = inject(PendingService);
  protected readonly icon = noticeIcon;
  private readonly popover = viewChild(SaPopover);

  constructor() {
    // Abrir la campana es haberlos visto, también lo que llegue mientras está abierta.
    effect(() => {
      if (this.popover()?.isOpen() && this.pending.total()) untracked(() => void this.pending.markSeen());
    });
  }

  protected go(item: PendingItem): void {
    this.pending.open(item);
    this.popover()?.hide();
  }

  protected close(): void {
    this.popover()?.hide();
  }
}
