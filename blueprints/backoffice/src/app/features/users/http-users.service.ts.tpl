import { Injectable } from '@angular/core';

import { apiRequest, type ApiMessages } from '@core/http/api-request';
import { UsersService, type BackofficePermission, type BackofficeRole, type UsersFilters, type UsersPage } from './users.service';

const MESSAGES: ApiMessages = (status, code) =>
  code === 'LAST_ADMINISTRATOR' ? 'Debe quedar al menos un administrador activo.' : status === 403 ? 'No tienes permiso para esta acción.' : code === 'INVALID_ACCESS_DATA' ? 'Revisa los datos: la cuenta debe existir y estar verificada.' : 'No se pudo completar la operación. Inténtalo nuevamente.';

/**
 * Los accesos contra tu API. Endpoints que espera (cámbialos por los tuyos): `GET /api/access/users?offset=&size=&q=&status=&role=`
 * → `UsersPage`; `PUT /api/access/users` con `{ email, roleIds, active }`; `GET|PUT|DELETE /api/access/roles`;
 * `GET /api/access/permissions`.
 */
@Injectable()
export class HttpUsersService extends UsersService {
  override users(offset = 0, filters: Partial<UsersFilters> = {}, size?: number): Promise<UsersPage> {
    const params = new URLSearchParams({ offset: String(offset) });
    if (size) params.set('size', String(size));
    for (const [name, value] of Object.entries(filters)) if (value) params.set(name, value);
    return this.request(`users?${params}`);
  }

  override roles(): Promise<BackofficeRole[]> {
    return this.request('roles');
  }

  override permissions(): Promise<BackofficePermission[]> {
    return this.request('permissions');
  }

  override saveUser(email: string, roleIds: string[], active: boolean): Promise<unknown> {
    return this.request('users', 'PUT', { email: email.trim(), roleIds, active });
  }

  override saveRole(id: string, name: string, permissions: string[], color: BackofficeRole['color'], icon: BackofficeRole['icon']): Promise<unknown> {
    return this.request('roles', 'PUT', { id, name, permissions, color, icon });
  }

  override deleteRole(id: string): Promise<unknown> {
    return this.request('roles', 'DELETE', { id });
  }

  private request<T>(resource: string, method: 'GET' | 'PUT' | 'DELETE' = 'GET', body?: unknown): Promise<T> {
    return apiRequest<T>(`/api/access/${resource}`, { method, body, timeout: 10000, messages: MESSAGES });
  }
}
