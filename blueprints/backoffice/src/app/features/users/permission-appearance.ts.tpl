export function permissionIcon(code: string): string {
  if (code === 'backoffice.access') return 'ShieldCheck';
  if (code.startsWith('storefront.')) return 'LayoutGrid';
  if (code.startsWith('orders.')) return 'Receipt';
  if (code.startsWith('messages.')) return 'Mail';
  if (code.startsWith('users.')) return code.endsWith('.manage') ? 'UserPlus' : 'Users';
  if (code.startsWith('roles.')) return code.endsWith('.manage') ? 'Settings' : 'ShieldCheck';
  if (code.startsWith('permissions.')) return 'Lock';
  return 'Lock';
}

export function permissionColor(code: string): string {
  if (code.startsWith('users.')) return 'var(--color-red-500)';
  if (code.startsWith('roles.')) return 'var(--color-pink-500)';
  if (code.startsWith('permissions.')) return 'var(--color-amber-500)';
  if (code.startsWith('storefront.')) return 'var(--color-blue-500)';
  if (code.startsWith('orders.')) return 'var(--color-green-500)';
  if (code.startsWith('messages.')) return 'var(--color-cyan-500)';
  return 'var(--color-violet-500)';
}

const MODULES: Readonly<Record<string, string>> = { messages: 'Buzón', users: 'Usuarios', roles: 'Roles', permissions: 'Permisos', storefront: 'Tienda', orders: 'Pedidos' };

/** A qué parte del backoffice pertenece un permiso. */
export const permissionModule = (code: string): string => MODULES[code.split('.')[0]] ?? 'Backoffice';
