<div class="flex flex-col gap-3">
  <sa-input [inputId]="inputId()" label="Buscar por nombre" placeholder="Nombre de la imagen" lucideIcon="Search" variant="on" (valueChange)="onSearch($event)" />

  @if (bucket() === 'site-images' || chips().length > 1) {
    <div class="flex flex-wrap gap-1.5" data-media-folders role="group" aria-label="Carpeta">
      <sa-button size="xsmall" [variant]="folder() === null ? undefined : 'outlined'" label="Todas" [ariaPressed]="folder() === null" (onClick)="folder.set(null)" />
      @for (option of chips(); track option.value) {
        <sa-button size="xsmall" [variant]="folder() === option.value ? undefined : 'outlined'" [label]="option.label" [ariaPressed]="folder() === option.value" (onClick)="folder.set(option.value)" />
      }
    </div>
  }

  <!-- Una sola región: el skeleton y las imágenes que lo reemplazan. -->
  <div class="flex flex-col gap-3" [saSkeletonRegion]="!failed() && loading()">
    @if (failed()) {
      <div class="flex flex-wrap items-center gap-2" role="alert">
        <p class="text-caption-1-regular text-(--app-error-color)">No se pudo cargar la biblioteca.</p>
        <sa-button variant="outlined" size="xsmall" label="Reintentar" (onClick)="reload()" />
      </div>
    } @else if (loading()) {
      <ul class="grid grid-cols-[repeat(auto-fill,minmax(min(100%,13rem),1fr))] gap-3">
        @for (index of skeletons(); track index) {
          <li class="flex min-w-0 flex-col gap-1.5 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-2" data-sk-row>
            <span class="block aspect-square w-full rounded-lg" data-sk-dynamic data-sk-box></span>
            <span class="text-caption-1-bold" data-sk-dynamic style="--sk-w: 6"></span>
            <span class="text-caption-2-regular" data-sk-dynamic style="--sk-w: 7"></span>
          </li>
        }
      </ul>
    } @else if (assets().length === 0) {
      <p class="rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-4 text-caption-1-regular text-(--app-text-muted)" data-media-empty role="status">
        @if (text()) {
          Ninguna imagen coincide con «{{ text() }}».
        } @else if (folder() !== null) {
          Todavía no hay imágenes en esta carpeta.
        } @else {
          Todavía no hay imágenes guardadas.
        }
      </p>
    } @else {
      <ul #tiles class="grid grid-cols-[repeat(auto-fill,minmax(min(100%,13rem),1fr))] gap-3">
        @for (asset of assets(); track asset.id) {
          <li class="group relative flex min-w-0 flex-col gap-1.5 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-2" data-media-tile>
            <span class="absolute top-3.5 right-3.5 z-10 flex opacity-0 transition-opacity group-hover:opacity-100 focus-within:opacity-100 [@media(hover:none)]:opacity-100">
              <sa-button size="xsmall" variant="text" icon="Eye" styleClass="sa-icon-overlay-btn" [ariaLabel]="'Ver ' + asset.name" (onClick)="previewing.set(asset)" />
            </span>
            @if (mode() === 'pick') {
              <button sa-button type="button" class="flex min-w-0 cursor-pointer flex-col gap-1.5 rounded-lg text-left focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-(--sa-primary-color)" data-media-pick [attr.aria-label]="'Elegir ' + asset.name" (click)="picked.emit(asset)">
                <ng-container *ngTemplateOutlet="thumb; context: { $implicit: asset, alt: '' }" />
                <ng-container *ngTemplateOutlet="caption; context: { $implicit: asset }" />
              </button>
            } @else {
              <ng-container *ngTemplateOutlet="thumb; context: { $implicit: asset, alt: asset.name }" />
              <ng-container *ngTemplateOutlet="caption; context: { $implicit: asset }" />
              <span data-media-remove class="flex w-full">
                <sa-button variant="text" severity="danger" size="xsmall" icon="Trash2" label="Borrar" styleClass="w-full justify-center" [ariaLabel]="'Borrar ' + asset.name" (onClick)="removeRequested.emit(asset)" />
              </span>
            }
          </li>
        }
      </ul>
      @if (loadMoreFailed()) {
        <div class="flex flex-wrap items-center justify-center gap-2" role="alert">
          <p class="text-caption-1-regular text-(--app-error-color)">No se pudieron cargar más imágenes.</p>
          <sa-button variant="outlined" size="xsmall" label="Reintentar" (onClick)="loadMore()" />
        </div>
      } @else if (next()) {
        <div class="flex justify-center">
          <sa-button variant="outlined" size="small" label="Cargar más" [loading]="loadingMore()" (onClick)="loadMore()" />
        </div>
      }
    }
  </div>
</div>

<sa-media-preview [visible]="previewing() !== null" (visibleChange)="$event || previewing.set(null)" [url]="previewing()?.url ?? ''" [fileName]="previewing()?.name ?? null" />

<!-- Lo que se dice de cada imagen: su nombre, de dónde es y si algo la usa. -->
<ng-template #caption let-asset>
  <span class="truncate text-caption-1-bold text-(--app-text-color)">{{ asset.name }}</span>
  <span class="text-caption-2-regular text-(--app-text-subtle)">{{ folderLabel(asset.folder) }} · {{ kilobytes(asset.bytes) }}</span>
</ng-template>

<!-- La miniatura, con la marca «En uso» encima cuando algo la usa. -->
<ng-template #thumb let-asset let-alt="alt">
  <div class="relative rounded-lg" data-sk-dynamic data-sk-box>
    <img class="aspect-square w-full rounded-lg bg-(--app-surface-bg) object-cover" [src]="asset.url" [alt]="alt" loading="lazy" decoding="async" />
    @if (asset.inUse) {
      <span class="absolute top-1.5 left-1.5 rounded-full bg-black/65 px-2 py-0.5 text-caption-2-bold text-white backdrop-blur-sm" data-media-in-use>En uso</span>
    }
  </div>
</ng-template>
