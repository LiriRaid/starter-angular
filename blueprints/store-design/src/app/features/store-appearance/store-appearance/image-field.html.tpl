<div class="flex flex-col gap-2" data-image-field>
  <div class="grid grid-cols-[auto_minmax(0,1fr)] items-center gap-x-3 gap-y-2">
    <__PREFIX__-image-tile [value]="value()" [label]="label().toLowerCase()" (valueChange)="write($event)" (uploadingChange)="onUploading($event)" (failed)="error.set($event)" />
    <sa-input class="min-w-0" [inputId]="inputId()" [label]="label()" variant="on" [value]="isTemporary() ? '' : value()" (valueChange)="write($event)" />
  </div>

  <div class="flex flex-wrap items-center gap-2">
    <sa-button variant="outlined" size="xsmall" icon="Image" label="Agregar imagen del almacenamiento" (onClick)="libraryNotice.set(true)" />
    @if (value()) {
      <sa-button variant="text" severity="danger" size="xsmall" label="Quitar" [ariaLabel]="'Quitar ' + label().toLowerCase()" [disabled]="uploading()" (onClick)="clear()" />
    }
  </div>
  @if (libraryNotice()) {
    <p class="text-caption-2-regular text-(--app-text-subtle)" role="status">La biblioteca de imágenes se conectará cuando configures el almacenamiento de la aplicación.</p>
  }

  @if (isTemporary() && showNotice()) {
    <p class="text-caption-2-regular text-(--app-text-subtle)" data-upload-notice>{{ notice }}</p>
  }
  @if (hint()) {
    <p class="text-caption-2-regular text-(--app-text-subtle)">{{ hint() }}</p>
  }
  @if (error()) {
    <p class="text-caption-2-regular text-(--app-error-color)" role="alert">{{ error() }}</p>
  }
</div>
