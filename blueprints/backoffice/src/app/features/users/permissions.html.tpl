<section class="flex min-w-0 flex-col gap-5">
  <sa-page-hero eyebrow="Administración" heading="Permisos" description="Catálogo de acciones disponibles en el backoffice. Los permisos se asignan a través de los roles.">
    <sa-kpi-grid [items]="kpis()" [loading]="loading() && !items().length" />
  </sa-page-hero>

  <section class="admin-toolbar flex flex-col gap-3" aria-labelledby="permissions-filters">
    <h2 id="permissions-filters" class="text-caption-2-bold uppercase tracking-wider text-(--app-text-subtle)">Control de permisos</h2>
    <div class="flex min-w-0 flex-wrap items-center gap-3">
      <sa-input class="min-w-0 flex-1 basis-72" inputId="permission-search" label="Buscar por nombre o código" lucideIcon="Search" variant="on" [value]="search()" (valueChange)="search.set($event)" />
      <sa-select class="min-w-0 basis-52" name="moduleFilter" label="Módulo" variant="on" [options]="moduleOptions()" optionLabel="name" optionValue="id" [searchable]="false" [ngModel]="moduleFilter() || 'all'" (ngModelChange)="chooseModule($event)" />
    </div>
  </section>

  @if (error()) {
    <div class="access-message" role="alert">
      <span class="text-caption-1-regular">{{ error() }}</span
      ><sa-button size="xsmall" variant="outlined" label="Reintentar" (onClick)="load()" />
    </div>
  }
  <ng-template #permissionCell let-row>
    <div class="flex min-w-0 items-center gap-3">
      <span class="permission-icon-box" data-sk-dynamic data-sk-box [style.--permission-color]="color(row.code)"><sa-icon [name]="icon(row.code)" size="18" /></span><span class="text-caption-1-semibold" data-sk-dynamic>{{ row.name }}</span>
    </div>
  </ng-template>
  <ng-template #codeCell let-row>
    <!-- Chip y código juntos, igual en la tabla y en la tarjeta. -->
    <span class="inline-flex items-center gap-2">
      <span class="permission-code-chip" data-sk-dynamic data-sk-box="pill" [style.--permission-color]="color(row.code)">{{ row.module ?? module(row.code) }}</span>
      <code class="text-caption-2-regular text-(--app-text-muted)" data-sk-dynamic>{{ row.code }}</code>
    </span>
  </ng-template>
  <sa-table [value]="filtered()" [columns]="columns" dataKey="code" [cellTemplates]="{ permission: permissionCell, code: codeCell }" [loading]="loading()" [skeletonPendingRows]="pendingItems()" [rows]="10" [rowsPerPageOptions]="[10, 25, 50]" tableMinWidth="36rem" [emptyMessage]="search() || moduleFilter() ? 'Ningún permiso coincide con los filtros.' : 'El catálogo de permisos está vacío.'" />
</section>
