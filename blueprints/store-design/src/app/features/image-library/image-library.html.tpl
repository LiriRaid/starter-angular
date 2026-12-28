<section class="flex flex-col gap-4">
  <sa-page-hero eyebrow="Sistema" heading="Biblioteca de imágenes" description="Reutiliza las imágenes de la tienda desde un mismo lugar. Una imagen que ya está subida no se vuelve a guardar.">
    @if (bucket() === 'product-images') {
      <sa-button hero-actions icon="Upload" label="Subir productos" (onClick)="addingProducts.set(true)" />
    } @else {
      <sa-button hero-actions icon="Upload" label="Subir imágenes" [loading]="uploading()" [disabled]="uploading()" (onClick)="openUpload()" />
    }
    <sa-kpi-grid [items]="kpis()" [loading]="loadingTotals()" />
  </sa-page-hero>

  @if (sample) {
    <p class="flex items-start gap-2 rounded-xl border border-dashed border-(--app-border-color) p-3 text-caption-1-regular text-(--app-text-muted)" role="note">
      <sa-icon class="mt-0.5 shrink-0" name="Info" size="16" />
      <span>Modo de ejemplo: lo que subas se ve aquí hasta recargar. Las imágenes se guardan de verdad cuando conectes el almacenamiento (<code>MEDIA_UPLOADER</code> y <code>MEDIA_LIBRARY</code>).</span>
    </p>
  }

  <sa-tabs [tabs]="tabs" [active]="bucket()" (activeChange)="select($event)" ariaLabel="Tipo de imágenes" />

  <input #files type="file" class="hidden" multiple [accept]="accept" aria-label="Elegir imágenes para subir" (change)="onFiles($event)" />
  @if (progress(); as current) {
    <__PREFIX__-upload-progress data-upload-progress [done]="current.done" [total]="current.total" [step]="current.step" />
  }
  @if (summaryLines().length) {
    <div class="flex flex-col gap-1 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-3 text-caption-1-regular text-(--app-text-color)" role="status" data-upload-summary>
      @for (line of summaryLines(); track $index) {
        <p>{{ line }}</p>
      }
    </div>
  }

  <__PREFIX__-media-grid [bucket]="bucket()" mode="manage" (removeRequested)="ask($event)" />
  <__PREFIX__-product-upload-dialog [(visible)]="addingProducts" (saved)="onProductsSaved()" />
</section>

<sa-modal [(visible)]="addingImages" title="Subir imágenes" width="min(92vw, 30rem)" [draggable]="false" [resizable]="false" showFooter>
  @if (addingImages()) {
    <div class="flex min-w-0 flex-col gap-4">
      <sa-select inputId="site-upload-folder" label="Carpeta donde se guardan" variant="on" [options]="folderOptions()" optionLabel="label" optionValue="value" [searchable]="false" [ngModel]="uploadFolder()" (ngModelChange)="uploadFolder.set($event)" />
      <div class="flex flex-wrap items-center gap-3">
        <sa-button size="small" variant="outlined" icon="Images" label="Elegir fotos" (onClick)="files.click()" />
        <span class="text-caption-1-regular text-(--app-text-muted)" data-picked>{{ picked().length ? picked().length + (picked().length === 1 ? ' foto elegida' : ' fotos elegidas') : 'Ninguna foto elegida' }}</span>
      </div>
      <__PREFIX__-file-previews [files]="picked()" removable (removed)="removePicked($event)" />
    </div>
  }
  <div modal-footer class="flex flex-wrap justify-end gap-2">
    <sa-button variant="outlined" size="small" icon="X" label="Cancelar" (onClick)="addingImages.set(false)" />
    <sa-button size="small" icon="Upload" label="Subir" [disabled]="!picked().length" (onClick)="uploadPicked()" />
  </div>
</sa-modal>

<sa-modal [visible]="target() !== null" (visibleChange)="$event || close()" title="Borrar imagen" width="min(92vw, 28rem)" [draggable]="false" [resizable]="false" showFooter>
  @if (target(); as current) {
    <div class="flex items-start gap-3">
      <img class="size-20 shrink-0 rounded-lg border border-(--app-border-color) object-cover" [src]="current.url" [alt]="current.name" />
      <div class="flex min-w-0 flex-col gap-2">
        <p class="text-caption-1-regular text-(--app-text-color)">
          Vas a borrar «{{ current.name }}» de la biblioteca y del almacenamiento. No se puede deshacer.
        </p>
        @if (current.inUse) {
          <p class="text-caption-1-regular text-(--app-text-color)" role="status">
            {{ inUseMessage }}
          </p>
        }
        @if (error()) {
          <p class="text-caption-1-regular text-(--app-error-color)" role="alert">{{ error() }}</p>
        }
      </div>
    </div>
  }
  <div modal-footer class="flex flex-wrap justify-end gap-2">
    <sa-button variant="outlined" size="small" icon="X" label="Cancelar" [disabled]="deleting()" (onClick)="close()" />
    <sa-button size="small" severity="danger" icon="Trash2" label="Borrar" [loading]="deleting()" [disabled]="target()?.inUse === true" (onClick)="confirm()" />
  </div>
</sa-modal>
