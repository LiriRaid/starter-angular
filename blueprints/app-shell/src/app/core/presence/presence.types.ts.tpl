const PRESENCE_STATUSES = ['online', 'away', 'busy', 'invisible'] as const;

/** Lo que un usuario muestra a los demás: `invisible` es como se ve un usuario desconectado. */
export type PresenceStatus = (typeof PRESENCE_STATUSES)[number];

export function isPresenceStatus(value: unknown): value is PresenceStatus {
  return typeof value === 'string' && (PRESENCE_STATUSES as readonly string[]).includes(value);
}

/** Icono dibujado en el punto de presencia de cada estado; `online` es un punto liso. */
export const PRESENCE_STATUS_ICONS: Readonly<Record<PresenceStatus, string | null>> = {
  online: null,
  away: 'Moon',
  busy: 'CircleMinus',
  invisible: 'CircleDot',
};

export function presenceStatusIcon(status: string | null | undefined): string | null {
  return isPresenceStatus(status) ? PRESENCE_STATUS_ICONS[status] : null;
}

export interface PresenceUser {
  readonly userId: string;
  readonly status: PresenceStatus;
}

/** Lo que el cliente pide al servidor que haga con su propio estado. */
export interface PresenceChange {
  readonly status: PresenceStatus;
  /** Verdadero cuando nadie lo eligió (el ausente por inactividad y la vuelta): el servidor conserva la elección y su duración. */
  readonly auto?: boolean;
  /** Cuánto dura un estado manual antes de que el usuario vuelva a en línea; sin valor significa hasta que se cambie. */
  readonly durationMinutes?: number | null;
}

/**
 * Lo que un transporte entrega al servicio, sea cual sea su formato de red:
 * - `welcome`: quién es este cliente, para distinguir sus eventos de los ajenos.
 * - `snapshot`: el estado de todos los usuarios, enviado al conectarse. `timerRemainingSeconds`
 *   es el tiempo que queda de la duración del estado del propio cliente.
 * - `update`: un usuario cambió de estado.
 */
export type PresenceEvent =
  | { readonly type: 'welcome'; readonly userId: string }
  | {
      readonly type: 'snapshot';
      readonly users: readonly PresenceUser[];
      readonly timerRemainingSeconds?: number;
      /** Lo que la persona eligió, para distinguir un ausente automático de uno elegido. */
      readonly chosenStatus?: PresenceStatus;
    }
  | {
      readonly type: 'update';
      readonly userId: string;
      readonly status: PresenceStatus;
      readonly timerRemainingSeconds?: number;
    };
