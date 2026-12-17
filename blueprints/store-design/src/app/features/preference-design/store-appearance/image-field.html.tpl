<div class="flex flex-col gap-2" data-image-field>
  <div class="flex items-end gap-3">
    <__PREFIX__-image-tile [value]="value()" [label]="label().toLowerCase()" (valueChange)="write($event)" (uploadingChange)="onUploading($event)" (failed)="error.set($event)" />
    <sa-input class="min-w-0 flex-1" [inputId]="inputId()" [label]="label()" variant="on" [value]="isTemporary() ? '' : value()" (valueChange)="write($event)" />
  </div>

  @if (value()) {
    <sa-button class="self-start" variant="text" severity="danger" size="xsmall" label="Quitar" [ariaLabel]="'Quitar ' + label().toLowerCase()" [disabled]="uploading()" (onClick)="clear()" />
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
