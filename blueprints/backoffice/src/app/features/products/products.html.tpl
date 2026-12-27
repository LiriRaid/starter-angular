<section class="flex min-w-0 flex-col gap-5">
  <sa-page-hero eyebrow="Sistema" heading="Productos" description="Sube tus productos con fotos, precio, variantes y unidades. Lo visible sale en la tienda.">
    @if (session.hasPermission('storefront.write')) {
      <sa-button hero-actions size="small" label="Nuevo producto" icon="Plus" (onClick)="open()" />
    }
    <sa-kpi-grid [items]="kpis()" [loading]="loading()" />
  </sa-page-hero>

  @if (error()) {
    <div class="flex flex-wrap items-center gap-3 text-(--app-error-color)" role="alert">
      <span class="text-caption-1-regular">{{ error() }}</span>
      <sa-button size="xsmall" variant="outlined" label="Reintentar" (onClick)="load()" />
    </div>
  }

  @if (pendingDelete(); as product) {
    <div class="flex flex-wrap items-center gap-3 rounded-xl border border-(--app-border-color) p-3" role="alert">
      <span class="text-caption-1-regular text-(--app-text-color)">¿Eliminar «{{ product.name }}»? No se puede deshacer.</span>
      <sa-button size="xsmall" severity="danger" label="Eliminar" [loading]="deleting()" (onClick)="remove(product)" />
      <sa-button size="xsmall" variant="outlined" label="Cancelar" (onClick)="pendingDelete.set(null)" />
    </div>
  }

  <section class="admin-toolbar flex flex-col gap-3" aria-labelledby="products-filters">
    <h2 id="products-filters" class="text-caption-2-bold uppercase tracking-wider text-(--app-text-subtle)">Control de productos</h2>
    <div class="flex min-w-0 flex-wrap items-center gap-3">
      <sa-input class="min-w-0 flex-1 basis-72" inputId="product-search" label="Buscar por nombre, marca, categoría o tipo" lucideIcon="Search" variant="on" [value]="search()" (valueChange)="search.set($event)" />
      <sa-select class="min-w-0 basis-44" name="brandFilter" label="Marca" variant="on" [options]="brandOptions()" optionLabel="name" optionValue="id" [searchable]="false" [ngModel]="brandFilter() || 'all'" (ngModelChange)="brandFilter.set($event === 'all' ? '' : $event)" />
      <sa-select class="min-w-0 basis-44" name="categoryFilter" label="Categoría" variant="on" [options]="categoryOptions()" optionLabel="name" optionValue="id" [searchable]="false" [ngModel]="categoryFilter() || 'all'" (ngModelChange)="categoryFilter.set($event === 'all' ? '' : $event)" />
      <sa-select class="min-w-0 basis-44" name="typeFilter" label="Tipo" variant="on" [options]="typeOptions()" optionLabel="name" optionValue="id" [searchable]="false" [ngModel]="typeFilter() || 'all'" (ngModelChange)="typeFilter.set($event === 'all' ? '' : $event)" />
      <sa-select class="min-w-0 basis-44" name="stateFilter" label="Estado" variant="on" [options]="stateOptions" optionLabel="name" optionValue="id" [searchable]="false" [ngModel]="stateFilter() || 'all'" (ngModelChange)="chooseState($event)" />
    </div>
  </section>

  <ng-template #nameCell let-row>
    <div class="flex min-w-0 items-center gap-3">
      @if (row.images[0]) {
        <span class="block size-11 shrink-0 rounded-lg" data-sk-dynamic data-sk-box><img class="size-11 rounded-lg object-cover" [src]="row.images[0]" alt="" loading="lazy" decoding="async" /></span>
      } @else {
        <span class="flex size-11 shrink-0 items-center justify-center rounded-lg bg-(--app-panel-muted-bg)" data-sk-dynamic data-sk-box><sa-icon name="Image" size="18" /></span>
      }
      <div class="flex min-w-0 flex-col">
        <span class="truncate text-caption-1-semibold" data-sk-dynamic>{{ row.name }}</span>
        @if (row.brand) {
          <span class="truncate text-caption-2-regular text-(--app-text-muted)" data-sk-dynamic>{{ row.brand }}</span>
        }
      </div>
    </div>
  </ng-template>
  <ng-template #categoryCell let-row><span data-sk-dynamic>{{ row.category ?? '—' }}{{ row.type ? ' · ' + row.type : '' }}</span></ng-template>
  <ng-template #priceCell let-row><span data-sk-dynamic>{{ price(row.price) }}</span></ng-template>
  <ng-template #sizeCell let-row><span data-sk-dynamic>{{ sizeNames(row) }}</span></ng-template>
  <ng-template #stockCell let-row><span data-sk-dynamic>{{ stock(row) === 0 ? 'Sin stock' : stock(row) }}</span></ng-template>
  <ng-template #stateCell let-row>
    <!-- Sin unidades ya no sale en la tienda: se dice, aunque siga marcada como visible. -->
    <span class="inline-flex flex-wrap items-center gap-1.5">
      @if (row.published && row.sizes && stock(row) === 0) {
        <sa-chip data-state="soldOut" data-sk-dynamic data-sk-box="pill" icon="Cancel" [color]="state.blocked">Agotado</sa-chip>
      } @else if (row.published) {
        <sa-chip data-sk-dynamic data-sk-box="pill" icon="Eye" [color]="state.active">Visible</sa-chip>
        @if (row.featured) {
          <sa-chip data-sk-dynamic data-sk-box="pill" icon="Star" color="var(--sa-primary-color)">Destacado</sa-chip>
        }
      } @else {
        <sa-chip data-sk-dynamic data-sk-box="pill" icon="EyeOff" [color]="state.disabled">Oculto</sa-chip>
      }
    </span>
  </ng-template>
  <ng-template #actionsCell let-row>
    <div class="flex items-center justify-center gap-2">
      @if (row.images.length) {
        <sa-button data-sk-dynamic data-sk-round size="small" variant="outlined" rounded="full" icon="Eye" [ariaLabel]="'Ver foto de ' + row.name" saTooltip="Ver" (onClick)="viewing.set(row)" />
      }
      @if (session.hasPermission('orders.manage')) {
        <sa-button data-sk-dynamic data-sk-round size="small" variant="outlined" rounded="full" icon="ShoppingBag" [ariaLabel]="'Vender en tienda: ' + row.name" saTooltip="Vender" [disabled]="!stock(row)" (onClick)="selling.set(row)" />
      }
      @if (session.hasPermission('storefront.write')) {
        <sa-button data-sk-dynamic data-sk-round size="small" variant="outlined" rounded="full" icon="Edit" [ariaLabel]="'Editar ' + row.name" saTooltip="Editar" (onClick)="open(row)" />
        <sa-button data-sk-dynamic data-sk-round size="small" variant="text" severity="danger" rounded="full" icon="Trash2" [ariaLabel]="'Eliminar ' + row.name" saTooltip="Eliminar" (onClick)="pendingDelete.set(row)" />
      }
    </div>
  </ng-template>

  <sa-table
    [value]="rows()"
    [columns]="columns"
    dataKey="id"
    itemLabel="productos"
    [cellTemplates]="{ name: nameCell, category: categoryCell, price: priceCell, size: sizeCell, stock: stockCell, published: stateCell, actions: actionsCell }"
    [loading]="loading()"
    [skeletonPendingRows]="pendingRows()"
    tableMinWidth="68rem"
    [emptyMessage]="search() || stateFilter() || categoryFilter() || typeFilter() || brandFilter() ? 'Ningún producto coincide con los filtros.' : 'Aún no hay productos. Crea el primero con «Nuevo producto».'"
  />

  <__PREFIX__-product-editor [(visible)]="editorOpen" [product]="editing()" />
  <sa-media-preview [visible]="viewing() !== null" (visibleChange)="$event || viewing.set(null)" [url]="viewing()?.images?.[0] ?? ''" [fileName]="viewing()?.name ?? null" />
  <__PREFIX__-media-decision-dialog />
  <__PREFIX__-store-sale [product]="selling()" (closed)="selling.set(null)" (sold)="refreshStock()" (outdated)="refreshStock()" />
</section>
