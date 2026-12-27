import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { FormControl, FormsModule } from '@angular/forms';
import { debounceTime } from 'rxjs';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { PresenceService } from '@core/presence/presence.service';
import { SessionService } from '@core/session/session.service';
import { SaAvatar, SaButton, SaCheckbox, SaInput, SaModal, SaSelect, SaTable } from '@shared/components';
import { SaKpiGrid, type SaKpi } from '@shared/components/sa-kpi-grid/sa-kpi-grid';
import { SaPageHero } from '@shared/components/sa-page-hero/sa-page-hero';
import type { SaTableColumn } from '@shared/components/sa-table/sa-table';
import { UsersService, type BackofficeUser, type BackofficeRole, type UsersFilters, type UsersSummary } from './users.service';
import { AlertService } from '@shared/services/alert.service';
import { SaTooltip } from '@shared/components/sa-tooltip/sa-tooltip.directive';
import { SaChip, STATE_COLORS } from '@shared/components/sa-chip/sa-chip';

const NO_FILTERS: UsersFilters = { q: '', status: '', role: '' };
/** La fila de ejemplo del skeleton: lo que se ve de cada cuenta. */
const PENDING_ROW = { name: 'Nombre y apellido', email: 'correo@ejemplo.com', roles: 'Administrador', active: true };
const PENDING_ROWS = 5;
const PENDING_SUMMARY = { total: 0, active: 0, administrators: 0 };

@Component({
  selector: '__PREFIX__-users',
  imports: [FormsModule, SaAvatar, SaButton, SaCheckbox, SaChip, SaInput, SaKpiGrid, SaModal, SaPageHero, SaSelect, SaTable, SaTooltip],
  templateUrl: './users.html',
  styleUrl: './users.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Users {
  protected readonly state = STATE_COLORS;
  private readonly alerts = inject(AlertService);
  readonly session = inject(SessionService);
  private readonly api = inject(UsersService);
  readonly users = signal<BackofficeUser[]>([]);
  readonly roles = signal<BackofficeRole[]>([]);
  readonly total = signal(0);
  readonly offset = signal(0);
  /** Las filas por página elegidas en la tabla. */
  readonly size = signal(10);
  readonly loading = signal(false);
  readonly saving = signal(false);
  readonly error = signal('');
  readonly notice = signal('');
  readonly editorOpen = signal(false);
  private readonly skeleton = inject(SkeletonRowsService);
  private readonly presence = inject(PresenceService);
  private latest = 0;
  readonly filters = signal<UsersFilters>(NO_FILTERS);
  readonly summary = signal<UsersSummary | null>(null);
  /** Cambia cuando cambian los filtros: la tabla vuelve a su primera página. */
  readonly pageReset = signal(0);
  readonly search = new FormControl('');
  readonly filtering = computed(() => Object.values(this.filters()).some(Boolean));
  readonly statusOptions = [
    { id: 'all', name: 'Todos' },
    { id: 'active', name: 'Activos' },
    { id: 'inactive', name: 'Inactivos' },
  ];
  readonly roleOptions = computed(() => [{ id: 'all', name: 'Todos' }, ...(this.summary()?.roles ?? [])]);
  /** Las cifras que anunció el API, para que cada barra mida lo mismo que el número que va a llegar. */
  private readonly pendingSummary = computed<UsersSummary>(() => ({
    ...this.skeleton.pending('users', 'summary', PENDING_SUMMARY, 1)[0],
    roles: this.skeleton.pending('users', 'roles', { name: 'Administrador' }, 1).map((role) => ({ id: role.id, name: role.name, users: 0 })),
  }));
  readonly kpis = computed<readonly SaKpi[]>(() => {
    const summary = this.summary() ?? (this.loading() ? this.pendingSummary() : null);
    return [
      { label: 'Con acceso', value: summary?.total ?? '—', meta: summary ? `${summary.active} activas` : '', icon: 'Users', live: true },
      { label: 'Activas', value: summary?.active ?? '—', meta: summary ? `${summary.total - summary.active} sin acceso` : '', icon: 'CircleCheck', live: true },
      { label: 'Administradores', value: summary?.administrators ?? '—', meta: summary ? 'Con control total' : '', icon: 'ShieldCheck', live: true },
      { label: 'Roles en uso', value: summary?.roles.length ?? '—', meta: summary?.roles.map((role) => role.name).join(', ') ?? '', icon: 'Lock', live: true },
    ];
  });
  readonly pendingUsers = computed<BackofficeUser[]>(() =>
    this.skeleton.pending('users', 'rows', PENDING_ROW, PENDING_ROWS).map((row) => ({ id: row.id, name: row.name, email: row.email, avatarUrl: null, active: row.active, roles: [], roleNames: [row.roles] })),
  );
  userEmail = '';
  userRoleIds: string[] = [];
  userActive = true;

  readonly columns: SaTableColumn[] = [
    { field: 'user', header: 'Usuario' },
    { field: 'email', header: 'Correo' },
    { field: 'roles', header: 'Roles' },
    { field: 'active', header: 'Estado' },
    { field: 'actions', header: 'Acciones', align: 'center', width: '8rem' },
  ];

  constructor() {
    this.search.valueChanges.pipe(debounceTime(300), takeUntilDestroyed()).subscribe((value) => {
      // La base admite 80 caracteres.
      const q = (value ?? '').trim().slice(0, 80);
      if (q !== this.filters().q) void this.filter({ q });
    });
    void this.load();
  }

  async filter(change: Partial<UsersFilters>): Promise<void> {
    this.filters.update((filters) => ({ ...filters, ...change }));
    this.offset.set(0);
    this.pageReset.update((value) => value + 1);
    await this.load();
  }

  async choose(name: 'status' | 'role', value: string): Promise<void> {
    const next = value === 'all' ? '' : value;
    if (next !== this.filters()[name]) await this.filter({ [name]: next });
  }

  async clearFilters(): Promise<void> {
    this.search.setValue('', { emitEvent: false });
    await this.filter(NO_FILTERS);
  }

  async load(): Promise<void> {
    const request = ++this.latest;
    this.loading.set(true);
    this.error.set('');
    try {
      const page = await this.api.users(this.offset(), this.filters(), this.size());
      // Una respuesta de una búsqueda anterior no pisa a la nueva.
      if (request !== this.latest) return;
      this.users.set(page.items);
      this.total.set(page.total);
      this.summary.set(page.summary ?? null);
      if (!this.filtering() && !this.offset()) {
        const summary = page.summary;
        this.skeleton.learn('users', {
          rows: page.items.map((user) => ({ name: user.name, email: user.email, roles: (user.roleNames ?? []).join(', '), active: user.active })),
          ...(summary && { summary: [{ total: summary.total, active: summary.active, administrators: summary.administrators }], roles: summary.roles.map((role) => ({ name: role.name })) }),
        });
      }
    } catch (error) {
      if (request === this.latest) this.error.set(error instanceof Error ? error.message : 'No se pudieron cargar los usuarios.');
    } finally {
      if (request === this.latest) this.loading.set(false);
    }
  }

  async editUser(user?: BackofficeUser): Promise<void> {
    if (!this.roles().length && this.session.hasPermission('roles.read')) {
      try {
        this.roles.set(await this.api.roles());
      } catch (error) {
        this.error.set(error instanceof Error ? error.message : 'No se pudieron cargar los roles.');
        return;
      }
    }
    this.userEmail = user?.email ?? '';
    this.userRoleIds = [...(user?.roles ?? [])];
    this.userActive = user?.active ?? true;
    this.editorOpen.set(true);
    this.error.set('');
    this.notice.set('');
  }

  roleNames(ids: string[], names: string[] | undefined, userId: string): string {
    if (names?.length) return names.join(', ');
    const currentUser = this.session.user();
    if (currentUser?.id === userId) {
      const sessionRoles = this.session.roles().map((role) => role.name);
      if (sessionRoles.length) return sessionRoles.join(', ');
    }
    return ids.map((id) => this.roles().find((role) => role.id === id)?.name ?? (id === 'administrator' ? 'Administrador' : id)).join(', ');
  }

  /** Cómo está cada cuenta ahora; quien no está conectado se ve como invisible. */
  presenceOf(id: string): string {
    return id === this.presence.selfId() ? this.presence.status() : (this.presence.users().get(id) ?? 'invisible');
  }

  avatarUrl(user: BackofficeUser): string | null {
    const current = this.session.user();
    return user.avatarUrl ?? (current?.id === user.id ? current.avatarUrl : null);
  }

  async page(page: number, size: number): Promise<void> {
    this.size.set(size);
    this.offset.set((page - 1) * size);
    await this.load();
  }

  async saveUser(): Promise<void> {
    if (!this.session.hasPermission('users.manage') || !this.userEmail.trim() || !this.userRoleIds.length || this.saving()) return;
    this.saving.set(true);
    this.error.set('');
    try {
      await this.api.saveUser(this.userEmail, this.userRoleIds, this.userActive);
      this.editorOpen.set(false);
      this.notice.set('Acceso actualizado.');
      this.alerts.showSuccess('Acceso actualizado', this.userEmail);
      await this.load();
      if (!(await this.session.check())) window.location.assign('/login');
    } catch (error) {
      this.error.set(error instanceof Error ? error.message : 'No se pudo guardar el acceso.');
      this.alerts.showError('No se guardó el acceso', this.error());
    } finally {
      this.saving.set(false);
    }
  }
}
