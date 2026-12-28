/** Quien se registró, con sus datos y lo que ha comprado. */
export interface Customer {
  readonly id: string;
  readonly email: string;
  readonly name: string;
  readonly phone: string | null;
  readonly address: string | null;
  readonly city: string | null;
  /** Provincia, estado o departamento. */
  readonly region: string | null;
  readonly photo: string | null;
  readonly since: string;
  readonly orders: number;
  readonly spent: number;
  /** Su conversación del chat web, si tiene. */
  readonly chat?: string | null;
  /** Hay correos con su dirección. */
  readonly mail?: boolean;
}

export interface CustomerPage {
  readonly items: readonly Customer[];
  readonly total: number;
  readonly summary: { readonly total: number; readonly recent: number; readonly buyers: number };
}

export const CUSTOMERS_PAGE_SIZE = 30;

/** Quien dejó su correo en el boletín. */
export interface Subscriber {
  readonly email: string;
  readonly at: string;
  /** Ya le salió la bienvenida. */
  readonly welcomed: boolean;
  /** Su correo ya tiene cuenta. */
  readonly account: boolean;
}

export interface SubscriberPage {
  readonly items: readonly Subscriber[];
  readonly total: number;
}

/**
 * Los clientes y los suscriptores del boletín. Por defecto, `InMemoryCustomersService` (en `provideSampleData()`); para
 * tu backend, `{ provide: CustomersService, useClass: HttpCustomersService }` en `app.config.ts`.
 */
export abstract class CustomersService {
  abstract list(search: string, page: number, size?: number): Promise<CustomerPage>;
  abstract subscribers(search: string, page: number, size?: number): Promise<SubscriberPage>;
}
