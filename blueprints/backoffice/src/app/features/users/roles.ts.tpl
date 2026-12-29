import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { isFiller } from '@shared/utils/skeleton-rows';
import { SaKpiGrid, type SaKpi } from '@shared/components/sa-kpi-grid/sa-kpi-grid';
import { SaPageHero } from '@shared/components/sa-page-hero/sa-page-hero';
import { SessionService } from '@core/session/session.service';
import { SaButton, SaCheckbox, SaIcon, SaInput, SaModal, SaSelect, SaTable } from '@shared/components';
import type { SaTableColumn } from '@shared/components/sa-table/sa-table';
import { UsersService, type BackofficeRole, type BackofficePermission } from './users.service';
import { permissionColor, permissionIcon, permissionModule } from './permission-appearance';
import { ROLE_COLORS, ROLE_ICONS } from './role-appearance';
import { AlertService } from '@shared/services/alert.service';
import { SaTooltip } from '@shared/components/sa-tooltip/sa-tooltip.directive';
import { SaChip } from '@shared/components/sa-chip/sa-chip';

@Component({
  selector: '__PREFIX__-backoffice-roles',
  imports: [SaChip, FormsModule, SaButton, SaCheckbox, SaIcon, SaInput, SaKpiGrid, SaModal, SaPageHero, SaSelect, SaTable, SaTooltip],
  templateUrl: './roles.html',
  styleUrl: './users.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Roles {
  private readonly alerts = inject(AlertService);
  readonly session = inject(SessionService);
  private readonly api = inject(UsersService);
  readonly rows = signal<BackofficeRole[]>([]);
  readonly permissions = signal<BackofficePermission[]>([]);
  readonly loading = signal(false);
  readonly saving = signal(false);
  readonly editorOpen = signal(false);
  readonly error = signal('');
  readonly notice = signal('');
  readonly pendingDelete = signal<string | null>(null);
  readonly editing = signal(false);
  readonly view = signal<'table' | 'cards'>('table');
  readonly colorOptions = [...ROLE_COLORS];
  readonly iconOptions = [...ROLE_ICONS];
  roleId = '';
  roleName = '';
  roleColor: BackofficeRole['color'] = 'violet';
  roleIcon: BackofficeRole['icon'] = 'ShieldCheck';
  rolePermissions = ['backoffice.access'];
  readonly columns: SaTableColumn[] = [
    { field: 'role', header: 'Rol' },
    { field: 'code', header: 'Código' },
    { field: 'permissions', header: 'Permisos' },
    { field: 'actions', header: 'Acciones', align: 'center', width: '8rem' },
  ];

  private readonly skeleton = inject(SkeletonRowsService);
  readonly search = signal('');
  readonly filtered = computed(() => {
    const text = this.search().trim().toLowerCase();
    return text ? this.rows().filter((role) => `${role.name} ${role.id}`.toLowerCase().includes(text)) : this.rows();
  });
  /** Mientras carga por primera vez, las filas y las cifras que anunció el API. */
  private readonly waiting = computed(() => this.loading() && !this.rows().length);
  readonly pendingRoles = computed<BackofficeRole[]>(() =>
    this.skeleton.pending('roles', 'rows', { name: 'Administrador', code: 'administrator', permissions: 6, isSystem: false, color: 'violet', icon: 'ShieldCheck' }, 3).map((row, position) => ({
      // La tabla muestra el código como identificador: el cargado o un relleno de su largo, distinto en cada fila.
      id: row.code === 'administrator' ? row.id : isFiller(row.code) ? row.code + '\u2060'.repeat(position + 1) : row.code,
      name: row.name,
      isSystem: row.isSystem,
      permissions: Array.from({ length: row.permissions }, () => ''),
      color: (isFiller(row.color) || !row.color ? 'violet' : row.color) as BackofficeRole['color'],
      icon: (isFiller(row.icon) || !row.icon ? 'ShieldCheck' : row.icon) as BackofficeRole['icon'],
    })),
  );
  readonly kpis = computed<readonly SaKpi[]>(() => {
    const figures = this.waiting() ? this.skeleton.figures('roles', { total: 0, system: 0, custom: 0, permissions: 0, most: 0, mostName: 'Administrador' }) : this.figures();
    return [
      { label: 'Roles', value: figures.total, meta: `${figures.system} ${figures.system === 1 ? 'protegido' : 'protegidos'}`, icon: 'ShieldCheck', live: true },
      { label: 'Personalizados', value: figures.custom, meta: 'Creados por tu equipo', icon: 'Users' },
      { label: 'Permisos del catálogo', value: figures.permissions || '—', meta: 'Se asignan a los roles', icon: 'Lock' },
      { label: 'El más completo', value: figures.most, meta: figures.mostName, icon: 'Crown', live: true },
    ];
  });

  private figures() {
    const roles = this.rows();
    const system = roles.filter((role) => role.isSystem).length;
    const most = roles.reduce<BackofficeRole | null>((top, role) => (role.permissions.length > (top?.permissions.length ?? -1) ? role : top), null);
    return { total: roles.length, system, custom: roles.length - system, permissions: this.permissions().length, most: most?.permissions.length ?? 0, mostName: most?.name ?? '' };
  }

  constructor() { void this.load(); }

  async load(): Promise<void> {
    this.loading.set(true);
    this.error.set('');
    try {
      const [roles, permissions] = await Promise.all([this.api.roles(), this.session.hasPermission('permissions.read') ? this.api.permissions() : Promise.resolve([])]);
      this.rows.set(roles);
      this.permissions.set(permissions);
      this.skeleton.learn('roles', { rows: roles.map((role) => ({ name: role.name, code: role.id, permissions: role.permissions.length, isSystem: role.isSystem, color: role.color, icon: role.icon })), summary: [this.figures()] });
    } catch (error) {
      this.error.set(error instanceof Error ? error.message : 'No se pudieron cargar los roles.');
    } finally { this.loading.set(false); }
  }

  edit(role?: BackofficeRole): void {
    if (role?.isSystem && role.id !== 'administrator') return;
    this.roleId = role?.id ?? '';
    this.roleName = role?.name ?? '';
    this.roleColor = role?.color ?? 'violet';
    this.roleIcon = role?.icon ?? 'ShieldCheck';
    this.rolePermissions = [...(role?.permissions ?? ['backoffice.access'])];
    this.editing.set(!!role);
    this.editorOpen.set(true);
    this.error.set('');
    this.notice.set('');
  }

  togglePermission(code: string, checked: boolean): void {
    this.rolePermissions = checked ? [...new Set([...this.rolePermissions, code])] : this.rolePermissions.filter((item) => item !== code);
  }
  permissionName(code: string): string { return this.permissions().find((permission) => permission.code === code)?.name ?? code; }
  permissionIcon(code: string): string { return permissionIcon(code); }
  permissionColor(code: string): string { return permissionColor(code); }
  roleColorValue(color: BackofficeRole['color']): string { return ROLE_COLORS.find((item) => item.value === color)?.color ?? 'var(--color-violet-500)'; }
  permissionModule(code: string): string { return permissionModule(code); }

  async save(): Promise<void> {
    if (!this.session.hasPermission('roles.manage') || !this.session.hasPermission('permissions.read') || !this.roleId.trim() || !this.roleName.trim() || this.saving()) return;
    this.saving.set(true);
    this.error.set('');
    try {
      await this.api.saveRole(this.roleId.trim(), this.roleName.trim(), this.rolePermissions, this.roleColor, this.roleIcon);
      this.editorOpen.set(false);
      this.notice.set('Rol guardado.');
      this.alerts.showSuccess('Rol guardado', this.roleName.trim());
      await this.load();
      if (!(await this.session.check())) window.location.assign('/login');
    } catch (error) {
      this.error.set(error instanceof Error ? error.message : 'No se pudo guardar el rol.');
      this.alerts.showError('No se guardó el rol', this.error());
    } finally { this.saving.set(false); }
  }

  async delete(id: string): Promise<void> {
    if (!this.session.hasPermission('roles.manage') || this.pendingDelete() !== id || this.saving()) return;
    this.saving.set(true);
    this.error.set('');
    try {
      await this.api.deleteRole(id);
      this.pendingDelete.set(null);
      this.notice.set('Rol eliminado.');
      this.alerts.showSuccess('Rol eliminado', 'Ya no se puede asignar.');
      await this.load();
    } catch (error) {
      this.error.set(error instanceof Error ? error.message : 'No se pudo eliminar el rol.');
      this.alerts.showError('No se eliminó el rol', this.error());
    } finally { this.saving.set(false); }
  }
}
