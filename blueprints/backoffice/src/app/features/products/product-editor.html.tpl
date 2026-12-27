<sa-modal [(visible)]="visible" [title]="product() ? 'Editar producto' : 'Nuevo producto'" [titleIcon]="product() ? 'Edit' : 'Plus'" width="min(94vw, 64rem)" [draggable]="false" [resizable]="false" showFooter>
  @if (visible()) {
    <form id="product-editor-form" class="flex min-w-0 flex-col gap-5" (submit)="$event.preventDefault(); save()">
      <div class="flex min-w-0 flex-col gap-4 sm:flex-row">
        <div class="flex w-32 shrink-0 self-center sm:self-stretch">
          @if (cover()) {
            <button sa-button type="button" class="relative block min-h-40 w-full cursor-pointer overflow-hidden rounded-xl border border-(--app-border-color) focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-(--sa-primary-color)" aria-label="Ver en grande la foto del producto" (click)="viewing.set(true)">
              <span class="absolute inset-0 block"><img class="size-full object-cover" [src]="cover()" alt="" decoding="async" /></span>
            </button>
          } @else {
            <span class="flex min-h-40 w-full items-center justify-center rounded-xl border border-dashed border-(--app-border-color) text-(--app-text-subtle)"><sa-icon name="Image" size="28" /></span>
          }
        </div>
        <div class="flex min-w-0 flex-1 flex-col gap-5">
          <div class="grid min-w-0 gap-3 sm:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
            <sa-input inputId="product-name" label="Nombre" variant="on" [value]="name()" (valueChange)="name.set($event)" />
            <sa-input inputId="product-price" [label]="'Precio (' + currency + ')'" type="number" variant="on" [value]="price()" (valueChange)="price.set($event)" />
          </div>
          <sa-textarea inputId="product-description" label="Descripción" variant="on" [rows]="3" [value]="description()" (valueChange)="description.set($event)" />
        </div>
      </div>

      <div class="grid min-w-0 gap-4 sm:grid-cols-3">
        @for (field of optionFields; track field.kind) {
          <div class="flex min-w-0 flex-col gap-2">
            <div class="flex items-center gap-2">
              <sa-select class="min-w-0 flex-1" [inputId]="'product-' + field.kind" [label]="field.label" variant="on" [options]="options()[field.kind]" optionLabel="label" optionValue="value" [ngModel]="selected()[field.kind]" (ngModelChange)="choose(field.kind, $event)" [ngModelOptions]="{ standalone: true }" />
              <sa-button size="small" variant="text" severity="danger" icon="Trash2" [ariaLabel]="'Borrar ' + field.label.toLowerCase() + ' elegida'" [disabled]="!selected()[field.kind]" (onClick)="removeOption(field.kind)" />
            </div>
            <div class="flex items-center gap-2">
              <sa-input class="min-w-0 flex-1" [inputId]="'product-new-' + field.kind" [label]="field.add" variant="on" [value]="added()[field.kind]" (valueChange)="write(field.kind, $event)" />
              <sa-button size="small" variant="outlined" icon="Plus" [ariaLabel]="'Agregar ' + field.label.toLowerCase()" [disabled]="!added()[field.kind].trim()" (onClick)="addOption(field.kind)" />
            </div>
          </div>
        }
      </div>

      <fieldset class="flex min-w-0 flex-col gap-2">
        <legend class="mb-2 text-caption-1-bold text-(--app-text-color)">Variantes y unidades</legend>
        @for (entry of sizes(); track $index; let index = $index) {
          <div class="flex items-center gap-2" data-size-row>
            <sa-input class="min-w-0 flex-1" [inputId]="'size-' + index" label="Variante" variant="on" [value]="entry.size" (valueChange)="setSize(index, { size: $event })" />
            <sa-input class="w-28" [inputId]="'stock-' + index" label="Unidades" type="number" variant="on" [value]="entry.stock" (valueChange)="setSize(index, { stock: $event })" />
            <sa-button size="small" variant="text" severity="danger" icon="Trash2" [ariaLabel]="'Quitar variante ' + (index + 1)" (onClick)="removeSize(index)" />
          </div>
        }
        @if (sizes().length < maxSizes) {
          <sa-button class="self-start" size="small" variant="dashed" icon="Plus" label="Agregar variante" (onClick)="addSize()" />
        }
      </fieldset>

      <fieldset class="flex min-w-0 flex-col gap-3">
        <legend class="mb-2 text-caption-1-bold text-(--app-text-color)">Fotos (la primera es la principal; cada una va con la variante de su mismo lugar)</legend>
        @for (image of images(); track $index; let index = $index) {
          <div class="flex items-start gap-2">
            <__PREFIX__-image-field class="min-w-0 flex-1" [removable]="false" bucket="product-images" [folder]="folder()" [inputId]="'product-image-' + index" [label]="'Foto ' + (index + 1) + (sizes().length > 1 && sizes()[index]?.size ? ' · variante ' + sizes()[index]!.size : '')" [value]="image" (valueChange)="setImage(index, $event)" />
            <sa-button size="small" variant="text" severity="danger" icon="Trash2" [ariaLabel]="'Quitar foto ' + (index + 1)" (onClick)="removeImage(index)" />
          </div>
        }
        @if (images().length < maxImages) {
          <sa-button class="self-start" size="small" variant="dashed" icon="Plus" label="Agregar foto" (onClick)="addImage()" />
        }
      </fieldset>

      <div class="flex flex-wrap gap-x-8 gap-y-3">
        <label class="flex items-center gap-3 text-caption-1-regular text-(--app-text-color)">
          Visible en la tienda
          <sa-toggle [checked]="published()" ariaLabel="Visible en la tienda" (changed)="published.set($event)" />
        </label>
        <label class="flex items-center gap-3 text-caption-1-regular text-(--app-text-color)">
          Destacado
          <sa-toggle [checked]="featured()" ariaLabel="Destacado" (changed)="featured.set($event)" />
        </label>
      </div>

      @if (error()) {
        <p class="text-caption-1-regular text-(--app-error-color)" role="alert">{{ error() }}</p>
      }
    </form>
  }
  <sa-media-preview [(visible)]="viewing" [url]="cover()" [fileName]="name()" />
  <div modal-footer class="flex flex-wrap justify-end gap-2">
    <sa-button size="small" variant="outlined" icon="X" label="Cancelar" (onClick)="visible.set(false)" />
    <sa-button size="small" type="submit" form="product-editor-form" icon="Check" label="Guardar producto" [loading]="saving()" />
  </div>
</sa-modal>
