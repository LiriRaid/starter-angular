import type { BackofficeRole } from './users.service';

export const ROLE_COLORS: readonly { value: BackofficeRole['color']; label: string; color: string }[] = [
  { value: 'violet', label: 'Violeta', color: 'var(--color-violet-500)' },
  { value: 'blue', label: 'Azul', color: 'var(--color-blue-500)' },
  { value: 'cyan', label: 'Cian', color: 'var(--color-cyan-500)' },
  { value: 'teal', label: 'Turquesa', color: 'var(--color-teal-500)' },
  { value: 'green', label: 'Verde', color: 'var(--color-green-500)' },
  { value: 'amber', label: 'Ámbar', color: 'var(--color-amber-500)' },
  { value: 'orange', label: 'Naranja', color: 'var(--color-orange-500)' },
  { value: 'red', label: 'Rojo', color: 'var(--color-red-500)' },
  { value: 'pink', label: 'Rosa', color: 'var(--color-pink-500)' },
];

export const ROLE_ICONS: readonly { value: BackofficeRole['icon']; label: string }[] = [
  { value: 'ShieldCheck', label: 'Escudo' },
  { value: 'Users', label: 'Usuarios' },
  { value: 'User', label: 'Usuario' },
  { value: 'Crown', label: 'Corona' },
  { value: 'Lock', label: 'Candado' },
  { value: 'Settings', label: 'Configuración' },
  { value: 'LayoutGrid', label: 'Cuadrícula' },
  { value: 'Palette', label: 'Paleta' },
];
