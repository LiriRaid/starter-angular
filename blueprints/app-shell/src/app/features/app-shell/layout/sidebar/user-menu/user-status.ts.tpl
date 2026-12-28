import { DOCUMENT } from '@angular/common';
import { DestroyRef, computed, effect, inject, signal } from '@angular/core';
import { PresenceService } from '@core/presence/presence.service';
import { presenceStatusIcon, type PresenceStatus } from '@core/presence/presence.types';
import type { SaPopover, SubPanelAnchor } from '@shared/components';
import { AlertService } from '@shared/services/alert.service';

/** Cuánto puede estar el puntero fuera de un panel antes de que se cierre, para cruzar el hueco hasta el siguiente. */
const PANEL_CLOSE_DELAY_MS = 300;

/**
 * El estado de la fila de presencia del menú de usuario y de sus dos subpaneles (los estados y, para los
 * que pueden terminar, cuánto duran), que se abren al pasar el puntero. El menú de usuario guarda uno y su
 * plantilla lo lee. Los subpaneles viven fuera del popover, cuyo panel está en la capa superior, así que
 * su posición sale del popover (`getSubPanelAnchor`).
 */
export class UserStatusMenu {
  private readonly alerts = inject(AlertService);
  private readonly presence = inject(PresenceService);
  private readonly document = inject(DOCUMENT);

  readonly status = this.presence.status;
  readonly statusIcon = presenceStatusIcon;

  readonly statusOptions: readonly { id: PresenceStatus; label: string; hasDuration: boolean }[] = [
    { id: 'online', label: 'En línea', hasDuration: false },
    { id: 'away', label: 'Ausente', hasDuration: true },
    { id: 'busy', label: 'Ocupado', hasDuration: true },
    { id: 'invisible', label: 'Invisible', hasDuration: true },
  ];

  readonly durationOptions: readonly { minutes: number | null; label: string }[] = [
    { minutes: 15, label: 'Durante 15 minutos' },
    { minutes: 60, label: 'Durante 1 hora' },
    { minutes: 480, label: 'Durante 8 horas' },
    { minutes: 1440, label: 'Durante 24 horas' },
    { minutes: 4320, label: 'Durante 3 días' },
    { minutes: null, label: 'Para siempre' },
  ];

  readonly statusSubPanelPos = signal<SubPanelAnchor | null>(null);
  readonly durationSubPanelPos = signal<SubPanelAnchor | null>(null);
  /** El estado cuyas duraciones muestra el segundo panel. */
  readonly hoveredStatus = signal<PresenceStatus | null>(null);

  /** `Ocupado · 1h`: el estado, y cuánto dura cuando dura. */
  readonly statusLabel = computed(() => {
    const status = this.status();
    const label = this.statusOptions.find((option) => option.id === status)?.label ?? 'En línea';
    const duration = this.presence.durationLabel();
    return duration && status !== 'online' ? `${label} · ${duration}` : label;
  });

  /** Mientras el estado elegido tiene fin, lo que se ve bajo el nombre: el estado y lo que le queda. */
  readonly countdownLabel = computed(() => (this.presence.durationLabel() && this.status() !== 'online' ? this.statusLabel() : null));

  private statusCloseTimer: ReturnType<typeof setTimeout> | null = null;
  private durationCloseTimer: ReturnType<typeof setTimeout> | null = null;

  /**
   * @param popover el popover del menú de usuario, para anclar los subpaneles a su panel
   * @param popoverOpen si está abierto: los subpaneles se cierran con él
   */
  constructor(
    private readonly popover: () => SaPopover | undefined,
    popoverOpen: () => boolean,
  ) {
    inject(DestroyRef).onDestroy(() => {
      this.clearStatusTimer();
      this.clearDurationTimer();
    });
    effect(() => {
      if (!popoverOpen()) this.closeStatusPanel();
    });
  }

  onStatusTriggerEnter(): void {
    this.clearStatusTimer();
    if (this.statusSubPanelPos() === null) {
      this.statusSubPanelPos.set(this.popover()?.getSubPanelAnchor() ?? null);
    }
  }

  onStatusTriggerLeave(): void {
    this.statusCloseTimer = setTimeout(() => this.closeStatusPanel(), PANEL_CLOSE_DELAY_MS);
  }

  onStatusPanelEnter(): void {
    this.clearStatusTimer();
    this.clearDurationTimer();
  }

  onStatusPanelLeave(): void {
    this.statusCloseTimer = setTimeout(() => this.closeStatusPanel(), PANEL_CLOSE_DELAY_MS);
  }

  /** El puntero está sobre una opción: las que pueden terminar abren las duraciones al lado. */
  onStatusOptionHover(id: PresenceStatus): void {
    this.clearDurationTimer();
    if (this.statusOptions.find((option) => option.id === id)?.hasDuration) {
      this.hoveredStatus.set(id);
      const statusPanel = this.document.querySelector<HTMLElement>(
        '.um-sub-panel:not(.um-sub-panel--duration)',
      );
      this.durationSubPanelPos.set(
        this.popover()?.getSubPanelAnchor(statusPanel ?? undefined) ?? null,
      );
    } else {
      this.hoveredStatus.set(null);
      this.durationSubPanelPos.set(null);
    }
  }

  onDurationPanelEnter(): void {
    this.clearDurationTimer();
    this.clearStatusTimer();
  }

  onDurationPanelLeave(): void {
    // El puntero salió de todo el recorrido, así que se cierran los dos paneles.
    this.durationCloseTimer = setTimeout(() => this.closeStatusPanel(), PANEL_CLOSE_DELAY_MS);
  }

  /** Un estado sin fin: en línea, o el que el usuario elige directamente. */
  selectStatusDirect(id: PresenceStatus): void {
    this.presence.setManualStatus(id, null);
    this.announce();
  }

  /** El estado señalado por `minutes`, o sin fin cuando `minutes` es null. */
  selectWithDuration(minutes: number | null): void {
    const status = this.hoveredStatus();
    if (status === null) return;
    this.presence.setManualStatus(status, minutes);
    this.announce();
  }

  private announce(): void {
    this.alerts.showSuccess('Estado actualizado', 'Cambiaste tu estado.');
  }

  private closeStatusPanel(): void {
    this.clearStatusTimer();
    this.clearDurationTimer();
    this.statusSubPanelPos.set(null);
    this.hoveredStatus.set(null);
    this.durationSubPanelPos.set(null);
  }

  private clearStatusTimer(): void {
    if (this.statusCloseTimer !== null) {
      clearTimeout(this.statusCloseTimer);
      this.statusCloseTimer = null;
    }
  }

  private clearDurationTimer(): void {
    if (this.durationCloseTimer !== null) {
      clearTimeout(this.durationCloseTimer);
      this.durationCloseTimer = null;
    }
  }
}
