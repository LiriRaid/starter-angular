<div class="flex flex-col gap-2" data-image-field>
  <div class="flex items-end gap-3">
    <span class="flex size-10 shrink-0 items-center justify-center overflow-hidden rounded-lg border border-(--app-border-color) bg-(--app-panel-muted-bg)">
      @if (value()) {
        <img class="size-full object-cover" [src]="value()" alt="" />
      } @else {
        <sa-icon name="ImageOff" size="16" color="var(--app-text-subtle)" />
      }
    </span>
    <sa-input class="min-w-0 flex-1" [inputId]="inputId()" [label]="label()" variant="on" [value]="value()" (valueChange)="write($event)" />
  </div>

  <div class="flex flex-wrap items-center gap-2">
    <sa-button variant="outlined" size="xsmall" icon="Image" iconSize="14" [label]="value() ? 'Cambiar imagen' : 'Agregar imagen'" [disabled]="!canUpload" [loading]="uploading()" (onClick)="choose()" />
    @if (value()) {
      <sa-button variant="text" severity="danger" size="xsmall" label="Quitar" [ariaLabel]="'Quitar ' + label().toLowerCase()" [disabled]="uploading()" (onClick)="clear()" />
    }
    <input #fileInput type="file" class="hidden" [accept]="accept" (change)="onFile($event)" />
  </div>

  @if (!canUpload && showNotice()) {
    <p class="text-caption-2-regular text-(--app-text-subtle)" data-upload-notice>Para subir fotos hay que conectar un almacenamiento. Mientras tanto, pega la dirección de la imagen.</p>
  }
  @if (hint()) {
    <p class="text-caption-2-regular text-(--app-text-subtle)">{{ hint() }}</p>
  }
  @if (error()) {
    <p class="text-caption-2-regular text-(--app-error-color)" role="alert">{{ error() }}</p>
  }
</div>
