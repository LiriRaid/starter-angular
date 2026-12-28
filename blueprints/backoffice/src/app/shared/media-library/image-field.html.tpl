<div class="flex flex-col gap-2" data-image-field>
  <div class="grid grid-cols-[auto_minmax(0,1fr)] items-center gap-x-3 gap-y-2">
    <__PREFIX__-image-tile [value]="value()" [folder]="folder()" [bucket]="bucket()" [label]="label().toLowerCase()" (valueChange)="write($event)" (uploadingChange)="onUploading($event)" (failed)="error.set($event)" />
    <sa-input class="min-w-0" [inputId]="inputId()" [label]="label()" variant="on" [value]="filename()" (valueChange)="write($event)" />
  </div>

  <div class="flex flex-wrap items-center gap-2">
    <sa-button variant="outlined" size="xsmall" icon="Image" label="Elegir de la biblioteca" [disabled]="uploading()" (onClick)="libraryOpen.set(true)" />
    @if (value()) {
      <sa-button variant="outlined" size="xsmall" icon="Eye" label="Ver en grande" [ariaLabel]="'Ver en grande ' + label().toLowerCase()" (onClick)="viewing.set(true)" />
      @if (removable()) {
        <sa-button variant="text" severity="danger" size="xsmall" label="Quitar" [ariaLabel]="'Quitar ' + label().toLowerCase()" [disabled]="uploading()" (onClick)="clear()" />
      }
    }
  </div>
  <sa-media-preview [(visible)]="viewing" [url]="value()" [fileName]="label()" />
  <__PREFIX__-media-picker-dialog [(visible)]="libraryOpen" [folder]="folder()" [bucket]="bucket()" (picked)="choose($event)" />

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
