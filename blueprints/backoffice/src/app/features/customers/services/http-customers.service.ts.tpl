import { Injectable } from '@angular/core';

import { apiRequest } from '@core/http/api-request';
import { keepPhoto } from '@shared/inbox/keep-photo';
import { CustomersService, type CustomerPage, type SubscriberPage } from './customers.service';

/** Los clientes contra tu API: `GET /api/customers?search=&page=` → `CustomerPage`; `GET /api/subscribers?search=&page=`. */
@Injectable()
export class HttpCustomersService extends CustomersService {
  override async list(search: string, page: number): Promise<CustomerPage> {
    const result = await apiRequest<CustomerPage>(`/api/customers?search=${encodeURIComponent(search)}&page=${page}`, { messages: () => 'No se pudieron cargar los clientes.' });
    return { ...result, items: result.items.map(keepPhoto) };
  }

  override subscribers(search: string, page: number): Promise<SubscriberPage> {
    return apiRequest<SubscriberPage>(`/api/subscribers?search=${encodeURIComponent(search)}&page=${page}`, { messages: () => 'No se pudo cargar el boletín.' });
  }
}
