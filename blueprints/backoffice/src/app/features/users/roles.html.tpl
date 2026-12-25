<section class="flex min-w-0 flex-col gap-5">
  <sa-page-hero eyebrow="Administración" heading="Roles" description="Define los perfiles de acceso al backoffice. El rol Administrador está protegido y siempre debe quedar al menos un administrador activo.">
    @if (session.hasPermission('roles.manage') && session.hasPermission('permissions.read')) {
      <sa-button hero-actions size="small" label="Crear rol" icon="Plus" (onClick)="edit()" />
    }
    <sa-kpi-grid [items]="kpis()" [loading]="loading() && !rows().length" />
  </sa-page-hero>

  @if (error()) {
    <div class="access-message" role="alert">
      <span class="text-caption-1-regular">{{ error() }}</span
      ><sa-button size="xsmall" variant="outlined" label="Reintentar" (onClick)="load()" />
    </div>
  }
  @if (notice()) {
    <p role="status" class="text-caption-1-regular text-(--app-status-online)">{{ notice() }}</p>
  }

  <ng-template #roleCell let-row>
    <div class="flex min-w-0 items-center gap-3">
      <span class="role-icon-box" data-sk-dynamic data-sk-box [style.--role-color]="roleColorValue(row.color)"><sa-icon [name]="row.icon" size="20" /></span>
      <div class="flex min-w-0 flex-col gap-0.5">
        <span class="truncate text-caption-1-semibold" data-sk-dynamic>{{ row.name }}</span>
        @if (row.isSystem) {
          <span class="text-caption-2-regular text-(--app-text-muted)" data-sk-dynamic>Rol protegido</span>
        }
      </div>
    </div>
  </ng-template>
  <ng-template #codeCell let-row><span data-sk-dynamic>{{ row.id }}</span></ng-template>
  <ng-template #permissionCount let-row>
    <span class="access-status" data-sk-dynamic data-sk-box="pill"><sa-icon name="Lock" size="14" />{{ row.permissions.length }} {{ row.permissions.length === 1 ? 'permiso' : 'permisos' }}</span>
  </ng-template>
  <ng-template #roleActions let-row>
    @if (session.hasPermission('roles.manage') && session.hasPermission('permissions.read')) {
      <div class="flex flex-wrap items-center justify-center gap-2"><sa-button data-sk-dynamic data-sk-round size="small" variant="outlined" rounded="full" icon="Edit" [ariaLabel]="'Editar rol ' + row.name" saTooltip="Editar" (onClick)="edit(row)" />@if (!row.isSystem) { <sa-button data-sk-dynamic data-sk-round size="small" variant="text" severity="danger" rounded="full" icon="Trash2" [ariaLabel]="'Eliminar rol ' + row.name" saTooltip="Eliminar" (onClick)="pendingDelete.set(row.id)" /> }</div>
    }
  </ng-template>
  <ng-template #permissionExpansion let-row>
    <div class="flex min-w-0 flex-col gap-3">
      <h2 class="text-caption-1-bold">Permisos de {{ row.name }}</h2>
      @if (row.permissions.length) {
        <ul class="permission-card-grid permission-card-grid--compact">
          @for (code of row.permissions; track code) {
            <li class="permission-card permission-card--compact" [style.--permission-color]="permissionColor(code)">
              <div class="flex min-w-0 items-start justify-between gap-2"><span class="permission-card__name text-caption-2-bold">{{ permissionName(code) }}</span><span class="permission-card__module text-caption-3-semibold">{{ permissionModule(code) }}</span></div><code class="permission-card__code text-caption-3-regular">{{ code }}</code>
            </li>
          }
        </ul>
      } @else {
        <p class="text-caption-1-regular text-(--app-text-muted)">Este rol no tiene permisos asignados.</p>
      }
    </div>
  </ng-template>
  <section class="admin-toolbar flex flex-col gap-3" aria-labelledby="roles-filters">
    <div class="flex min-h-8 flex-wrap items-center justify-between gap-2">
      <h2 id="roles-filters" class="text-caption-2-bold uppercase tracking-wider text-(--app-text-subtle)">Control de roles</h2>
      <div class="flex gap-1" role="group" aria-label="Vista de roles">
        <sa-button size="xsmall" [variant]="view() === 'table' ? 'outlined' : 'text'" icon="List" label="Tabla" (onClick)="view.set('table')" />
        <sa-button size="xsmall" [variant]="view() === 'cards' ? 'outlined' : 'text'" icon="LayoutGrid" label="Tarjetas" (onClick)="view.set('cards')" />
      </div>
    </div>
    <sa-input class="w-full" inputId="role-search" label="Buscar por nombre o código" lucideIcon="Search" variant="on" [value]="search()" (valueChange)="search.set($event)" />
  </section>
  @if (view() === 'table') {
    <sa-table [value]="filtered()" [columns]="columns" dataKey="id" [cellTemplates]="{ role: roleCell, code: codeCell, permissions: permissionCount, actions: roleActions }" [loading]="loading()" [skeletonPendingRows]="pendingRoles()" [expandable]="true" expandButtonLabel="Mostrar permisos del rol" [rowExpansionTemplate]="permissionExpansion" tableMinWidth="44rem" [emptyMessage]="search() ? 'Ningún rol coincide con la búsqueda.' : 'Aún no hay roles disponibles.'" />
  } @else {
    <div class="grid min-w-0 gap-3 sm:grid-cols-2 xl:grid-cols-3">
      @for (role of filtered(); track role.id) {
        <article class="admin-role-card flex min-w-0 flex-col gap-3 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-4" [style.--role-color]="roleColorValue(role.color)">
          <header class="flex min-w-0 items-start justify-between gap-3"><span class="flex min-w-0 items-center gap-3"><span class="role-icon-box" [style.--role-color]="roleColorValue(role.color)"><sa-icon [name]="role.icon" size="24" /></span><span class="flex min-w-0 flex-col"><strong class="truncate text-caption-1-semibold" [style.color]="roleColorValue(role.color)">{{ role.name }}</strong><small class="text-caption-2-regular text-(--app-text-muted)">{{ role.id }}</small></span></span>@if (session.hasPermission('roles.manage')) { <sa-button data-sk-dynamic data-sk-round size="small" variant="outlined" rounded="full" icon="Edit" [ariaLabel]="'Editar rol ' + role.name" saTooltip="Editar" (onClick)="edit(role)" /> }</header>
          <span class="text-caption-2-regular text-(--app-text-muted)">{{ role.permissions.length }} permisos{{ role.isSystem ? ' · Rol protegido' : '' }}</span>
          <div class="grid min-w-0 gap-1.5 sm:grid-cols-2">@for (code of role.permissions; track code) { <span class="role-permission-chip flex min-w-0 items-center gap-2 rounded-lg text-caption-1-regular" [style.--permission-color]="permissionColor(code)"><sa-icon [name]="permissionIcon(code)" size="18" /><span class="min-w-0">{{ permissionName(code) }}</span></span> }</div>
        </article>
      }
    </div>
  }

  @if (pendingDelete(); as id) {
    <div class="access-message" role="alert"><span class="text-caption-1-regular">Eliminar el rol quitará sus asignaciones. ¿Deseas continuar?</span><sa-button size="xsmall" severity="danger" label="Confirmar eliminación" [loading]="saving()" (onClick)="delete(id)" /><sa-button size="xsmall" variant="outlined" label="Cancelar" (onClick)="pendingDelete.set(null)" /></div>
  }

  <sa-modal [(visible)]="editorOpen" [title]="editing() ? 'Editar rol' : 'Crear rol'" titleIcon="ShieldCheck" [draggable]="false" [showFooter]="true" width="min(42rem, calc(100vw - 2rem))">
    <form id="role-editor-form" class="flex min-w-0 flex-col gap-5" (ngSubmit)="save()">
      <sa-input name="roleCode" label="Código del rol" placeholder="editor" [(ngModel)]="roleId" [readonlyInput]="editing()" [required]="true" />
      <sa-input name="roleName" label="Nombre del rol" [(ngModel)]="roleName" [required]="true" />
      <sa-select name="roleColor" label="Color del rol" [options]="colorOptions" optionLabel="label" optionValue="value" optionColor="color" optionShape="swatch" [searchable]="false" [preferBelow]="true" [(ngModel)]="roleColor" />
      <sa-select name="roleIcon" label="Icono del rol" [options]="iconOptions" optionLabel="label" optionValue="value" optionIcon="value" [searchable]="false" [preferBelow]="true" [(ngModel)]="roleIcon" />
      <fieldset class="flex min-w-0 flex-col gap-3">
        <legend class="text-caption-1-bold">Permisos</legend>
        <div class="grid gap-3 sm:grid-cols-2">
          @for (permission of permissions(); track permission.code) {
            <label class="flex min-w-0 items-center gap-2 text-caption-1-regular"><sa-checkbox [ngModel]="rolePermissions.includes(permission.code)" (ngModelChange)="togglePermission(permission.code, $event)" [ngModelOptions]="{ standalone: true }" [disabled]="permission.code === 'backoffice.access'" [ariaLabel]="permission.name" /><span class="min-w-0">{{ permission.name }}</span></label>
          }
        </div>
      </fieldset>
      @if (error()) { <p class="text-caption-1-regular text-(--app-status-busy)" role="alert">{{ error() }}</p> }
    </form>
    <div modal-footer class="flex items-center justify-end gap-2">
      <sa-button size="small" variant="outlined" icon="X" label="Cancelar" [disabled]="saving()" (onClick)="editorOpen.set(false)" />
      <sa-button size="small" type="submit" form="role-editor-form" icon="Check" label="Guardar rol" [loading]="saving()" [disabled]="saving() || !roleId.trim() || !roleName.trim()" />
    </div>
  </sa-modal>

</section>
