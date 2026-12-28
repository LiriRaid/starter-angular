import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, inject, viewChild } from '@angular/core';
import { Router, RouterOutlet } from '@angular/router';
import { BUSINESS } from '@core/common/business';
import { SESSION_LOST } from '@core/http/api-request';
import { PendingService } from '@shared/inbox/pending.service';
import { PresenceService } from '@core/presence/presence.service';
import { SessionService } from '@core/session/session.service';
import { takeWelcome } from '@core/session/welcome';
import { SidebarStatus } from '../enums/sidebar-status.enum';
import { Sidebar } from '../sidebar/sidebar';
import { DesignUpdateNotice } from '../design-update-notice/design-update-notice';
import { LayoutService } from '../../services/layout.service';
import { Header } from '../header/header';
import { AlertService } from '@shared/services/alert.service';
import { SessionsDialog } from '@shared/sessions/sessions-dialog';

@Component({
  selector: '__PREFIX__-main',
  imports: [SessionsDialog, RouterOutlet, Sidebar, Header, DesignUpdateNotice],
  templateUrl: './main.html',
  styleUrl: './main.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: {
    '(window:resize)': 'onResize()',
    // Volver a la pestaña, o que el servidor rechace una petición: se revisa si la sesión sigue siendo de este equipo.
    '(window:focus)': 'revalidate()',
    '(document:visibilitychange)': 'revalidate()',
    [`(window:${SESSION_LOST})`]: 'revalidate()',
  },
})
export class Main {
  readonly SidebarStatus = SidebarStatus;
  readonly layoutService = inject(LayoutService);

  private readonly routeContainer = viewChild<ElementRef<HTMLElement>>('routeContainer');
  private skipFirstActivation = true;
  private readonly session = inject(SessionService);
  private readonly router = inject(Router);
  private checking = false;

  constructor() {
    const presence = inject(PresenceService);
    // Los contadores, la campana y el sonido viven mientras la cáscara.
    inject(DestroyRef).onDestroy(inject(PendingService).start());
    presence.start();
    if (takeWelcome()) inject(AlertService).showSuccess('Sesión iniciada', `Entraste a la administración de ${BUSINESS.name}.`);
    inject(DestroyRef).onDestroy(() => presence.stop());
  }

  async revalidate(): Promise<void> {
    if (this.checking || document.hidden || this.session.signingOut()) return;
    this.checking = true;
    try {
      await this.session.check();
      if (!this.session.signedIn()) await this.router.navigateByUrl(this.session.loginUrl());
    } finally {
      this.checking = false;
    }
  }

  onResize(): void {
    this.layoutService.setMobile(window.innerWidth < 1024);
  }

  onRouteActivate(): void {
    if (this.skipFirstActivation) {
      this.skipFirstActivation = false;
      return;
    }

    const el = this.routeContainer()?.nativeElement;
    if (!el) return;

    el.classList.remove('route-entering');
    void el.offsetWidth;
    el.classList.add('route-entering');
  }
}
