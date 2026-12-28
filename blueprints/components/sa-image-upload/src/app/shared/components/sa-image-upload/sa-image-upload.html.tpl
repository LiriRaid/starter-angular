<button
  type="button"
  class="sa-image-upload"
  [class.has-image]="imageUrl()"
  [attr.data-size]="size()"
  [disabled]="disabled()"
  [attr.aria-disabled]="loading() || null"
  [attr.aria-label]="name()"
  [attr.aria-busy]="loading()"
  [title]="name()"
  (click)="choose()"
>
  @if (imageUrl(); as url) {
    <img class="sa-image-upload-image" [src]="url" alt="" />
  }
  <span class="sa-image-upload-icon">
    <sa-icon [name]="loading() ? 'Loader' : 'ImageUp'" [spin]="loading()" [size]="iconSize()" />
  </span>
</button>
<input #fileInput type="file" hidden [accept]="accept()" (change)="onFileInputChange($event)" />
