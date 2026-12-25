<section class="flex min-w-0 flex-col gap-5">
  <sa-page-hero eyebrow="Administración" heading="Usuarios" description="Gestiona quién puede entrar al backoffice y con qué roles. Solo cuentas autorizadas y verificadas; no incluye clientes de la tienda.">
    @if (session.hasPermission('users.manage') && session.hasPermission('roles.read')) {
      <sa-button hero-actions size="small" label="Asignar acceso" icon="UserPlus" (onClick)="editUser()" />
    }
    <sa-kpi-grid [items]="kpis()" [loading]="loading() && !summary()" />
  </sa-page-hero>

  <section class="admin-toolbar flex flex-col gap-3" aria-labelledby="users-filters">
    <div class="flex min-h-8 flex-wrap items-center justify-between gap-2">
      <h2 id="users-filters" class="text-caption-2-bold uppercase tracking-wider text-(--app-text-subtle)">Control de usuarios</h2>
      @if (filtering()) {
        <sa-button size="xsmall" variant="outlined" icon="X" label="Limpiar filtros" (onClick)="clearFilters()" />
      }
    </div>
    <div class="flex min-w-0 flex-wrap items-center gap-3">
      <sa-input class="min-w-0 flex-1 basis-72" inputId="user-search" label="Buscar por nombre o correo" lucideIcon="Search" variant="on" [value]="search.value ?? ''" (valueChange)="search.setValue($event)" />
      <sa-select class="min-w-0 basis-44" name="statusFilter" label="Estado" variant="on" [options]="statusOptions" optionLabel="name" optionValue="id" [searchable]="false" [ngModel]="filters().status || 'all'" (ngModelChange)="choose('status', $event)" />
      <sa-select class="min-w-0 basis-52" name="roleFilter" label="Rol" variant="on" [options]="roleOptions()" optionLabel="name" optionValue="id" [searchable]="false" [ngModel]="filters().role || 'all'" (ngModelChange)="choose('role', $event)" />
    </div>
  </section>

  @if (error()) {
    <div class="access-message" role="alert">
      <span class="text-caption-1-regular">{{ error() }}</span>
      <sa-button size="xsmall" variant="outlined" label="Reintentar" (onClick)="load()" />
    </div>
  }
  @if (notice()) {
    <p role="status" class="text-caption-1-regular text-(--app-status-online)">{{ notice() }}</p>
  }

  <ng-template #userCell let-row>
    <div class="flex min-w-0 items-center gap-3">
      <sa-avatar data-sk-dynamic data-sk-round mode="presence" [presenceStatus]="presenceOf(row.id)" [imageUrl]="avatarUrl(row)" [label]="row.name.slice(0, 1).toUpperCase()" [size]="40" [alt]="'Avatar de ' + row.name" />
      <span class="min-w-0 truncate text-caption-1-semibold" data-sk-dynamic>{{ row.name }}</span>
    </div>
  </ng-template>
  <ng-template #emailCell let-row><span data-sk-dynamic>{{ row.email }}</span></ng-template>
  <ng-template #roleCell let-row><span data-sk-dynamic>{{ roleNames(row.roles, row.roleNames, row.id) }}</span></ng-template>
  <ng-template #statusCell let-row>
    <span class="access-status" data-sk-dynamic data-sk-box="pill" [class.access-status--inactive]="!row.active"> <sa-icon [name]="row.active ? 'CircleCheck' : 'X'" size="15" />{{ row.active ? 'Activo' : 'Inactivo' }} </span>
  </ng-template>
  <ng-template #actionsCell let-row>
    @if (session.hasPermission('users.manage') && session.hasPermission('roles.read')) {
      <sa-button data-sk-dynamic data-sk-round size="small" variant="outlined" rounded="full" icon="Edit" [ariaLabel]="'Editar acceso de ' + row.name" saTooltip="Editar" (onClick)="editUser(row)" />
    }
  </ng-template>
  <sa-table [value]="users()" [columns]="columns" [dataKey]="'id'" [cellTemplates]="{ user: userCell, email: emailCell, roles: roleCell, active: statusCell, actions: actionsCell }" [loading]="loading()" [skeletonPendingRows]="pendingUsers()" [pageReset]="pageReset()" [rows]="25" [rowsPerPageOptions]="[25]" [lazy]="true" [lazyTotalRecords]="total()" (pageChange)="page($event.page)" tableMinWidth="54rem" [emptyMessage]="filtering() ? 'Ninguna cuenta coincide con los filtros.' : 'Aún no hay usuarios con acceso administrativo. Usa Asignar acceso para agregar una cuenta verificada.'" />

  <sa-modal [(visible)]="editorOpen" title="Acceso del usuario" titleIcon="UserPlus" [draggable]="false" [showFooter]="true" width="min(38rem, calc(100vw - 2rem))">
    <form id="user-access-form" class="flex min-w-0 flex-col gap-5" (ngSubmit)="saveUser()">
      <p class="text-caption-1-regular text-(--app-text-muted)">La cuenta debe existir en tu sistema de acceso. Aquí no se crean contraseñas.</p>
      <sa-input name="accountEmail" type="email" label="Correo de la cuenta" [(ngModel)]="userEmail" [required]="true" />
      <sa-select name="accountRoles" label="Roles" [options]="roles()" optionLabel="name" optionValue="id" [multiselect]="true" [preferBelow]="true" [(ngModel)]="userRoleIds" />
      <label class="flex items-center gap-2 text-caption-1-regular"><sa-checkbox name="accountActive" [(ngModel)]="userActive" ariaLabel="Acceso activo" />Acceso activo</label>
      @if (error()) {
        <p class="text-caption-1-regular text-(--app-status-busy)" role="alert">{{ error() }}</p>
      }
    </form>
    <div modal-footer class="flex items-center justify-end gap-2">
      <sa-button size="small" variant="outlined" icon="X" label="Cancelar" [disabled]="saving()" (onClick)="editorOpen.set(false)" />
      <sa-button size="small" type="submit" form="user-access-form" icon="Check" label="Guardar acceso" [loading]="saving()" [disabled]="saving() || !userEmail.trim() || userRoleIds.length === 0" />
    </div>
  </sa-modal>
</section>
