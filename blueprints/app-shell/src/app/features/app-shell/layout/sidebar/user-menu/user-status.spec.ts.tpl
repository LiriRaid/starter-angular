import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { PresenceService } from '@core/presence/presence.service';
import { PRESENCE_TRANSPORT, type PresenceTransport } from '@core/presence/presence.transport';
import type { PresenceChange } from '@core/presence/presence.types';
import type { SaPopover } from '@shared/components';

import { UserStatusMenu } from './user-status';

describe('UserStatusMenu', () => {
  let sent: PresenceChange[];
  let open: ReturnType<typeof signal<boolean>>;
  let anchorCalls: (HTMLElement | undefined)[];
  let menu: UserStatusMenu;

  beforeEach(() => {
    vi.useFakeTimers();
    sent = [];
    anchorCalls = [];
    const transport: PresenceTransport = {
      connect: () => undefined,
      send: (change) => sent.push(change),
      disconnect: () => undefined,
    };
    TestBed.configureTestingModule({
      providers: [{ provide: PRESENCE_TRANSPORT, useValue: transport }],
    });
    open = signal(true);
    const popover = {
      getSubPanelAnchor: (anchor?: HTMLElement) => {
        anchorCalls.push(anchor);
        return { top: 10, left: 20 };
      },
    } as unknown as SaPopover;
    menu = TestBed.runInInjectionContext(
      () =>
        new UserStatusMenu(
          () => popover,
          () => open(),
        ),
    );
    TestBed.tick();
  });

  afterEach(() => {
    TestBed.inject(PresenceService).stop();
    vi.useRealTimers();
  });

  it('lista los cuatro estados de la referencia, en español, y cuáles pueden terminar', () => {
    expect(
      menu.statusOptions.map((option) => [option.id, option.label, option.hasDuration]),
    ).toEqual([
      ['online', 'En línea', false],
      ['away', 'Ausente', true],
      ['busy', 'Ocupado', true],
      ['invisible', 'Invisible', true],
    ]);
    expect(menu.durationOptions.at(-1)).toEqual({ minutes: null, label: 'Para siempre' });
  });

  it('etiqueta el estado, con cuánto dura cuando dura', () => {
    expect(menu.statusLabel()).toBe('En línea');
    expect(menu.countdownLabel()).toBeNull();
    TestBed.inject(PresenceService).setManualStatus('busy', 60);
    expect(menu.status()).toBe('busy');
    expect(menu.statusLabel()).toBe('Ocupado · 1:00:00');
    expect(menu.countdownLabel()).toBe('Ocupado · 1:00:00');
    TestBed.inject(PresenceService).setManualStatus('busy');
    expect(menu.statusLabel()).toBe('Ocupado');
    expect(menu.countdownLabel()).toBeNull();
  });

  it('abre el panel del estado junto al popover cuando el puntero entra en la fila', () => {
    menu.onStatusTriggerEnter();
    expect(menu.statusSubPanelPos()).toEqual({ top: 10, left: 20 });
  });

  it('cierra los paneles un momento después de que salga el puntero, salvo que vuelva', () => {
    menu.onStatusTriggerEnter();
    menu.onStatusTriggerLeave();
    menu.onStatusPanelEnter();
    vi.advanceTimersByTime(500);
    expect(menu.statusSubPanelPos()).not.toBeNull();

    menu.onStatusPanelLeave();
    vi.advanceTimersByTime(300);
    expect(menu.statusSubPanelPos()).toBeNull();
  });

  it('abre las duraciones solo en los estados que pueden terminar', () => {
    menu.onStatusTriggerEnter();
    menu.onStatusOptionHover('busy');
    expect(menu.hoveredStatus()).toBe('busy');
    expect(menu.durationSubPanelPos()).not.toBeNull();

    menu.onStatusOptionHover('online');
    expect(menu.hoveredStatus()).toBeNull();
    expect(menu.durationSubPanelPos()).toBeNull();
  });

  it('aplica el estado señalado por el tiempo elegido, o sin fin', () => {
    menu.onStatusOptionHover('busy');
    menu.selectWithDuration(60);
    menu.selectWithDuration(null);
    expect(sent).toEqual([
      { status: 'busy', auto: false, durationMinutes: 60 },
      { status: 'busy', auto: false },
    ]);
  });

  it('aplica de inmediato un estado sin fin', () => {
    menu.selectStatusDirect('invisible');
    expect(sent).toEqual([{ status: 'invisible', auto: false }]);
  });

  it('no hace nada cuando se elige una duración sin estado', () => {
    menu.selectWithDuration(15);
    expect(sent).toEqual([]);
  });

  it('cierra los paneles junto con el popover', () => {
    menu.onStatusTriggerEnter();
    menu.onStatusOptionHover('away');
    open.set(false);
    TestBed.tick();
    expect(menu.statusSubPanelPos()).toBeNull();
    expect(menu.durationSubPanelPos()).toBeNull();
    expect(menu.hoveredStatus()).toBeNull();
  });
});
