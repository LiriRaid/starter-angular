import { Injectable } from '@angular/core';

import { apiRequest } from '@core/http/api-request';
import { keepPhoto } from '@shared/inbox/keep-photo';
import { CUSTOMERS_PAGE_SIZE, CustomersService, type CustomerPage, type SubscriberPage } from './customers.service';

/** Los clientes contra tu API: `GET /api/customers?search=&page=&size=` → `CustomerPage`; `GET /api/subscribers?search=&page=&size=`. */
@Injectable()
export class HttpCustomersService extends CustomersService {
  override async list(search: string, page: number, size = CUSTOMERS_PAGE_SIZE): Promise<CustomerPage> {
    const result = await apiRequest<CustomerPage>(`/api/customers?search=${encodeURIComponent(search)}&page=${page}&size=${size}`, { messages: () => 'No se pudieron cargar los clientes.' });
    return { ...result, items: result.items.map(keepPhoto) };
  }

  override subscribers(search: string, page: number, size = CUSTOMERS_PAGE_SIZE): Promise<SubscriberPage> {
    return apiRequest<SubscriberPage>(`/api/subscribers?search=${encodeURIComponent(search)}&page=${page}&size=${size}`, { messages: () => 'No se pudo cargar el boletín.' });
  }
}
