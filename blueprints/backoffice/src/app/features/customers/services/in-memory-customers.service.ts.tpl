import { Injectable } from '@angular/core';

import { ago, clone, sampleDelay } from '@shared/data/sample-delay';
import { CUSTOMERS_PAGE_SIZE, CustomersService, type Customer, type CustomerPage, type Subscriber, type SubscriberPage } from './customers.service';

const NAMES = ['Ana López', 'Carlos Méndez', 'Lucía Herrera', 'Mateo Ríos', 'Valeria Torres', 'Diego Castillo', 'Camila Ruiz', 'Tomás Navarro', 'Isabela Paredes', 'Sebastián Flores', 'Mariana Ortiz', 'Gabriel Suárez'];

const CUSTOMERS: readonly Customer[] = NAMES.map((name, index) => {
  const email = `${name.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(' ', '.')}@ejemplo.com`;
  return {
    id: `cu-${index + 1}`,
    email,
    name,
    phone: index % 3 === 2 ? null : `+1 555 01${String(10 + index).padStart(2, '0')}`,
    address: index % 3 === 2 ? null : 'Calle 1 #23',
    city: index % 3 === 2 ? null : ['Ciudad Norte', 'Valle Alto', 'Puerto Azul'][index % 3]!,
    region: index % 3 === 2 ? null : ['Centro', 'Sur', 'Oeste'][index % 3]!,
    photo: null,
    since: ago((index + 1) * 60 * 24 * 9),
    orders: Math.max(0, 6 - index),
    spent: Math.max(0, 6 - index) * 48,
    chat: index < 5 ? `c-${index + 1}` : null,
    mail: index < 4,
  };
});

const SUBSCRIBERS: readonly Subscriber[] = [
  ...CUSTOMERS.slice(0, 5).map((customer, index) => ({ email: customer.email, at: ago(index * 600 + 30), welcomed: true, account: true })),
  { email: 'novedades.fan@ejemplo.com', at: ago(80), welcomed: true, account: false },
  { email: 'ofertas@ejemplo.com', at: ago(1500), welcomed: false, account: false },
];

const matches = (search: string, ...fields: (string | null)[]): boolean => !search.trim() || fields.join(' ').toLowerCase().includes(search.trim().toLowerCase());

/** Los clientes y suscriptores de ejemplo, para ver la pantalla antes de conectar tu API (`HttpCustomersService`). */
@Injectable()
export class InMemoryCustomersService extends CustomersService {
  override async list(search: string, page: number): Promise<CustomerPage> {
    await sampleDelay();
    const items = CUSTOMERS.filter((customer) => matches(search, customer.name, customer.email, customer.city));
    return clone({
      items: items.slice(page * CUSTOMERS_PAGE_SIZE, (page + 1) * CUSTOMERS_PAGE_SIZE),
      total: items.length,
      summary: { total: CUSTOMERS.length, recent: CUSTOMERS.filter((customer) => Date.now() - Date.parse(customer.since) < 30 * 86_400_000).length, buyers: CUSTOMERS.filter((customer) => customer.orders > 0).length },
    });
  }

  override async subscribers(search: string, page: number): Promise<SubscriberPage> {
    await sampleDelay();
    const items = SUBSCRIBERS.filter((subscriber) => matches(search, subscriber.email));
    return clone({ items: items.slice(page * CUSTOMERS_PAGE_SIZE, (page + 1) * CUSTOMERS_PAGE_SIZE), total: items.length });
  }
}
