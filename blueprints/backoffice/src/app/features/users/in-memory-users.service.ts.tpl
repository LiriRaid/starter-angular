import { Injectable } from '@angular/core';

import { SAMPLE_PERMISSIONS, SAMPLE_PERMISSION_CODES } from '@core/session/sample-permissions';
import { clone, sampleDelay } from '@shared/data/sample-delay';
import { USERS_PAGE_SIZE, UsersService, type BackofficePermission, type BackofficeRole, type BackofficeUser, type UsersFilters, type UsersPage } from './users.service';

const ROLES: BackofficeRole[] = [
  { id: 'r-admin', name: 'Administrador', isSystem: true, permissions: [...SAMPLE_PERMISSION_CODES], color: 'violet', icon: 'Crown' },
  { id: 'r-sales', name: 'Ventas', isSystem: false, permissions: ['backoffice.access', 'orders.read', 'orders.manage', 'messages.read', 'messages.manage'], color: 'green', icon: 'Users' },
  { id: 'r-support', name: 'Soporte', isSystem: false, permissions: ['backoffice.access', 'messages.read', 'messages.manage', 'orders.read'], color: 'cyan', icon: 'User' },
  { id: 'r-design', name: 'Diseño', isSystem: false, permissions: ['backoffice.access', 'design.write', 'storefront.read', 'storefront.write'], color: 'pink', icon: 'Palette' },
];

const USERS: BackofficeUser[] = [
  { id: 'u-admin', name: 'Administrador de ejemplo', email: 'admin@ejemplo.com', avatarUrl: null, active: true, roles: ['r-admin'] },
  { id: 'u-2', name: 'Sofía Ramírez', email: 'sofia.ramirez@ejemplo.com', avatarUrl: null, active: true, roles: ['r-sales'] },
  { id: 'u-3', name: 'Andrés Molina', email: 'andres.molina@ejemplo.com', avatarUrl: null, active: true, roles: ['r-support'] },
  { id: 'u-4', name: 'Paula Vega', email: 'paula.vega@ejemplo.com', avatarUrl: null, active: true, roles: ['r-sales', 'r-support'] },
  { id: 'u-5', name: 'Javier Soto', email: 'javier.soto@ejemplo.com', avatarUrl: null, active: false, roles: ['r-design'] },
];

/**
 * Las cuentas, roles y permisos de ejemplo, en memoria: dar acceso, cambiar roles y crear o borrar roles funciona hasta
 * recargar. Reemplázalo por `HttpUsersService` cuando tengas tu API.
 */
@Injectable()
export class InMemoryUsersService extends UsersService {
  private people = clone(USERS);
  private roleList = clone(ROLES);

  override async users(offset = 0, filters: Partial<UsersFilters> = {}, size = USERS_PAGE_SIZE): Promise<UsersPage> {
    await sampleDelay();
    const query = filters.q?.trim().toLowerCase() ?? '';
    const named = this.people.map((user) => ({ ...user, roleNames: user.roles.map((id) => this.roleList.find((role) => role.id === id)?.name ?? id) }));
    const matching = named.filter(
      (user) =>
        (!query || `${user.name} ${user.email}`.toLowerCase().includes(query)) &&
        (!filters.status || user.active === (filters.status === 'active')) &&
        (!filters.role || user.roles.includes(filters.role)),
    );
    return clone({
      items: matching.slice(offset, offset + size),
      total: matching.length,
      summary: {
        total: this.people.length,
        active: this.people.filter((user) => user.active).length,
        administrators: this.people.filter((user) => user.active && user.roles.includes('r-admin')).length,
        roles: this.roleList.map((role) => ({ id: role.id, name: role.name, users: this.people.filter((user) => user.roles.includes(role.id)).length })),
      },
    });
  }

  override async roles(): Promise<BackofficeRole[]> {
    await sampleDelay();
    return clone(this.roleList);
  }

  override async permissions(): Promise<BackofficePermission[]> {
    await sampleDelay();
    return clone([...SAMPLE_PERMISSIONS]);
  }

  override async saveUser(email: string, roleIds: string[], active: boolean): Promise<unknown> {
    await sampleDelay(200);
    const address = email.trim().toLowerCase();
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(address)) throw new Error('Revisa los datos: la cuenta debe existir y estar verificada.');
    const current = this.people.find((user) => user.email.toLowerCase() === address);
    const admins = this.people.filter((user) => user.active && user.roles.includes('r-admin') && user !== current);
    if (current?.roles.includes('r-admin') && (!active || !roleIds.includes('r-admin')) && admins.length === 0) throw new Error('Debe quedar al menos un administrador activo.');
    if (current) Object.assign(current, { roles: [...roleIds], active });
    else this.people.push({ id: `u-${this.people.length + 1}`, name: address.split('@')[0]!.replace(/[._-]+/g, ' ').replace(/\b\w/g, (letter) => letter.toUpperCase()), email: address, avatarUrl: null, active, roles: [...roleIds] });
    return null;
  }

  override async saveRole(id: string, name: string, permissions: string[], color: BackofficeRole['color'], icon: BackofficeRole['icon']): Promise<unknown> {
    await sampleDelay(200);
    if (!name.trim()) throw new Error('El rol necesita un nombre.');
    const current = this.roleList.find((role) => role.id === id);
    if (current?.isSystem) Object.assign(current, { name: name.trim(), color, icon });
    else if (current) Object.assign(current, { name: name.trim(), permissions: [...permissions], color, icon });
    else this.roleList.push({ id, name: name.trim(), isSystem: false, permissions: [...permissions], color, icon });
    return null;
  }

  override async deleteRole(id: string): Promise<unknown> {
    await sampleDelay(200);
    if (this.roleList.find((role) => role.id === id)?.isSystem) throw new Error('El rol de administrador no se puede borrar.');
    this.roleList = this.roleList.filter((role) => role.id !== id);
    for (const user of this.people) user.roles = user.roles.filter((role) => role !== id);
    return null;
  }
}
