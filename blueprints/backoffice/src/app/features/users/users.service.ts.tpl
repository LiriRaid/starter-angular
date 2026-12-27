export interface BackofficeUser {
  id: string;
  name: string;
  email: string;
  avatarUrl: string | null;
  active: boolean;
  roles: string[];
  roleNames?: string[];
}
export interface UsersFilters {
  readonly q: string;
  readonly status: '' | 'active' | 'inactive';
  readonly role: string;
}
/** Todas las cuentas con acceso, sin importar la búsqueda. */
export interface UsersSummary {
  total: number;
  active: number;
  administrators: number;
  roles: { id: string; name: string; users: number }[];
}
export interface UsersPage {
  items: BackofficeUser[];
  total: number;
  summary?: UsersSummary;
}
export interface BackofficeRole {
  id: string;
  name: string;
  isSystem: boolean;
  permissions: string[];
  color: 'violet' | 'blue' | 'cyan' | 'teal' | 'green' | 'amber' | 'orange' | 'red' | 'pink';
  icon: 'ShieldCheck' | 'Users' | 'User' | 'Crown' | 'Lock' | 'Settings' | 'LayoutGrid' | 'Palette';
}
export interface BackofficePermission {
  code: string;
  name: string;
}

export const USERS_PAGE_SIZE = 25;

/**
 * Las cuentas del panel, sus roles y el catálogo de permisos. Por defecto, `InMemoryUsersService` (en
 * `provideSampleData()`); para tu backend, `{ provide: UsersService, useClass: HttpUsersService }` en `app.config.ts`.
 */
export abstract class UsersService {
  abstract users(offset?: number, filters?: Partial<UsersFilters>, size?: number): Promise<UsersPage>;
  abstract roles(): Promise<BackofficeRole[]>;
  abstract permissions(): Promise<BackofficePermission[]>;
  /** Da acceso a una cuenta (por su correo) con sus roles, o lo quita con `active: false`. */
  abstract saveUser(email: string, roleIds: string[], active: boolean): Promise<unknown>;
  /** Crea o cambia un rol; un `id` nuevo lo crea. */
  abstract saveRole(id: string, name: string, permissions: string[], color: BackofficeRole['color'], icon: BackofficeRole['icon']): Promise<unknown>;
  abstract deleteRole(id: string): Promise<unknown>;
}
