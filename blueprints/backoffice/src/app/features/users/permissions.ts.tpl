import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { SaButton, SaIcon, SaInput, SaSelect, SaTable } from '@shared/components';
import { SaKpiGrid, type SaKpi } from '@shared/components/sa-kpi-grid/sa-kpi-grid';
import { SaPageHero } from '@shared/components/sa-page-hero/sa-page-hero';
import type { SaTableColumn } from '@shared/components/sa-table/sa-table';
import { UsersService, type BackofficePermission } from './users.service';
import { permissionColor, permissionIcon, permissionModule } from './permission-appearance';

@Component({
  selector: '__PREFIX__-backoffice-permissions',
  imports: [FormsModule, SaButton, SaIcon, SaInput, SaKpiGrid, SaPageHero, SaSelect, SaTable],
  templateUrl: './permissions.html',
  styleUrl: './users.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Permissions {
  private readonly api = inject(UsersService);
  readonly items = signal<BackofficePermission[]>([]);
  readonly loading = signal(false);
  readonly error = signal('');
  private readonly skeleton = inject(SkeletonRowsService);
  readonly search = signal('');
  readonly moduleFilter = signal('');
  private readonly modules = computed(() => [...new Set(this.items().map((item) => this.module(item.code)))]);
  readonly moduleOptions = computed(() => [{ id: 'all', name: 'Todos' }, ...this.modules().map((name) => ({ id: name, name }))]);
  readonly filtered = computed(() => {
    const text = this.search().trim().toLowerCase();
    const wanted = this.moduleFilter();
    return this.items().filter((item) => (!wanted || this.module(item.code) === wanted) && (!text || `${item.name} ${item.code}`.toLowerCase().includes(text)));
  });
  private readonly waiting = computed(() => this.loading() && !this.items().length);
  readonly pendingItems = computed(() => this.skeleton.pending('permissions', 'rows', { name: 'Consultar usuarios', code: 'users.read', module: 'Usuarios' }, 8).map((row) => ({ name: row.name, code: row.code, module: row.module, id: row.id })));
  readonly kpis = computed<readonly SaKpi[]>(() => {
    const figures = this.waiting() ? this.skeleton.figures('permissions', { total: 0, modules: 0, moduleNames: 'Backoffice', read: 0, write: 0 }) : this.figures();
    return [
      { label: 'Permisos', value: figures.total, meta: 'En el catálogo', icon: 'Lock' },
      { label: 'Módulos', value: figures.modules, meta: figures.moduleNames, icon: 'LayoutGrid', live: true },
      { label: 'De consulta', value: figures.read, meta: 'Solo leen', icon: 'Eye' },
      { label: 'De cambios', value: figures.write, meta: 'Crean, editan o borran', icon: 'Edit' },
    ];
  });

  private figures() {
    const items = this.items();
    return {
      total: items.length,
      modules: this.modules().length,
      moduleNames: this.modules().join(', '),
      read: items.filter((item) => item.code.endsWith('.read')).length,
      write: items.filter((item) => /\.(manage|write)$/.test(item.code)).length,
    };
  }

  chooseModule(value: string): void {
    this.moduleFilter.set(value === 'all' ? '' : value);
  }
  readonly columns: SaTableColumn[] = [
    { field: 'permission', header: 'Permiso' },
    { field: 'code', header: 'Código' },
  ];

  constructor() {
    void this.load();
  }

  async load(): Promise<void> {
    this.loading.set(true);
    this.error.set('');
    try {
      this.items.set(await this.api.permissions());
      this.skeleton.learn('permissions', { rows: this.items().map(({ name, code }) => ({ name, code, module: this.module(code) })), summary: [this.figures()] });
    } catch (error) {
      this.error.set(error instanceof Error ? error.message : 'No se pudo cargar el catálogo de permisos.');
    } finally {
      this.loading.set(false);
    }
  }

  icon(code: string): string {
    return permissionIcon(code);
  }

  color(code: string): string {
    return permissionColor(code);
  }

  module(code: string): string {
    return permissionModule(code);
  }
}
