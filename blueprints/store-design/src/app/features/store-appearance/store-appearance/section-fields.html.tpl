<div class="flex flex-col gap-4">
  @for (field of fields(); track field.key) {
    @switch (field.kind) {
      @case ('textarea') {
        <div class="flex flex-col gap-1">
          <sa-textarea [inputId]="inputId(field.key)" [label]="field.label" variant="on" [rows]="3" [value]="text(field.key)" (valueChange)="set(field.key, $event)" />
          @if (field.hint) {
            <span class="text-caption-2-regular text-(--app-text-subtle)">{{ field.hint }}</span>
          }
        </div>
      }
      @case ('select') {
        <sa-select [inputId]="inputId(field.key)" [label]="field.label" variant="on" [options]="field.options" optionLabel="label" optionValue="value" [searchable]="false" [ngModel]="text(field.key)" (ngModelChange)="set(field.key, $event)" />
      }
      @case ('toggle') {
        <label class="flex items-center justify-between gap-3 text-caption-1-regular text-(--app-text-color)">
          {{ field.label }}
          <sa-toggle [checked]="flag(field.key)" [ariaLabel]="field.label" (changed)="set(field.key, $event)" />
        </label>
      }
      @case ('number') {
        <sa-input [inputId]="inputId(field.key)" type="number" [label]="field.label" variant="on" [min]="field.min" [max]="field.max" [value]="text(field.key)" (valueChange)="setNumber(field.key, $event)" />
      }
      @case ('items') {
        <div class="flex flex-col gap-2">
          <div class="flex items-center justify-between gap-2">
            <span class="text-caption-1-bold text-(--app-text-color)">{{ field.label }}</span>
            <sa-button variant="outlined" size="xsmall" icon="Edit" iconSize="14" [label]="'Editar ' + field.label.toLowerCase()" [disabled]="uploads() > 0" (onClick)="editing.set(field.key)" />
          </div>
          <ul class="flex flex-col gap-1.5">
            @for (item of items(field.key); track $index; let index = $index) {
              <li class="flex min-w-0 items-center gap-2.5 rounded-lg border border-(--app-border-color) bg-(--app-panel-muted-bg) p-1.5">
                @let key = imageKey(field);
                @if (key) {
                  <span class="flex size-8 shrink-0 items-center justify-center overflow-hidden rounded-md border border-(--app-border-color) text-(--app-text-subtle)" data-item-thumbnail>
                    @if (item[key]; as url) {
                      <img class="size-full object-cover" [src]="url" alt="" />
                    } @else {
                      <sa-icon name="Image" size="14" />
                    }
                  </span>
                }
                <span class="min-w-0 flex-1 truncate text-caption-1-regular text-(--app-text-color)" data-item-summary>{{ itemSummary(field, item, index) }}</span>
                @if (key) {
                  <__PREFIX__-image-tile size="small" [showImage]="false" [label]="'imagen de ' + itemSummary(field, item, index)" [value]="item[key] ?? ''" (valueChange)="setItem(field.key, index, key, $event)" (uploadingChange)="onUploading($event)" (failed)="setItemError(field.key, $event)" />
                  @if (item[key]) {
                    <sa-button variant="text" severity="danger" size="xsmall" icon="Trash2" iconSize="14" [ariaLabel]="'Quitar imagen de ' + itemSummary(field, item, index)" [disabled]="uploads() > 0" (onClick)="setItem(field.key, index, key, '')" />
                  }
                }
              </li>
            }
          </ul>
          @if (hasTemporaryImage(field)) {
            <p class="text-caption-2-regular text-(--app-text-subtle)" data-upload-notice>{{ notice }}</p>
          }
          @if (itemErrors()[field.key]; as error) {
            <p class="text-caption-2-regular text-(--app-error-color)" role="alert">{{ error }}</p>
          }
          @if (editing() === field.key) {
            <__PREFIX__-section-items-editor [section]="section()" [field]="field" [visible]="true" (visibleChange)="$event || editing.set(null)" />
          }
        </div>
      }
      @case ('products') {
        <div class="flex flex-col gap-2" data-product-field>
          <div class="flex items-center justify-between gap-2">
            <span class="text-caption-1-bold text-(--app-text-color)">{{ field.label }} <span class="text-caption-2-regular text-(--app-text-subtle)">({{ productCount() }})</span></span>
            <sa-button variant="outlined" size="xsmall" icon="Edit" iconSize="14" label="Editar nombres y precios" [disabled]="productCount() === 0" (onClick)="editing.set(field.key)" />
          </div>
          @if (editing() === field.key) {
            <__PREFIX__-store-products-editor [section]="section()" [visible]="true" (visibleChange)="$event || editing.set(null)" />
          }
        </div>
      }
      @case ('image') {
        <__PREFIX__-image-field [inputId]="inputId(field.key)" [label]="field.label" [hint]="field.hint" [value]="text(field.key)" (valueChange)="set(field.key, $event)" />
      }
      @default {
        <div class="flex flex-col gap-1">
          <sa-input [inputId]="inputId(field.key)" [label]="field.label" variant="on" [value]="text(field.key)" (valueChange)="set(field.key, $event)" />
          @if (field.hint) {
            <span class="text-caption-2-regular text-(--app-text-subtle)">{{ field.hint }}</span>
          }
        </div>
      }
    }
  }

  <fieldset class="flex flex-col gap-4 border-t border-(--app-border-color) pt-4" data-section-sizes>
    <legend class="float-left mb-1 w-full text-caption-1-bold text-(--app-text-color)">Tamaños {{ section().type === 'header' ? 'del header' : 'de la sección' }}</legend>
    @for (size of sizes(); track size.role) {
      <sa-select [inputId]="inputId('size-' + size.role)" [label]="size.label" variant="on" [options]="size.options" optionLabel="label" optionValue="value" [searchable]="false" [ngModel]="size.value" (ngModelChange)="design.setSectionSize(section().id, size.role, $event)" />
    }
  </fieldset>

  <fieldset class="flex flex-col gap-4 border-t border-(--app-border-color) pt-4" data-section-colors>
    <legend class="float-left mb-1 w-full text-caption-1-bold text-(--app-text-color)">Colores {{ section().type === 'header' ? 'del header' : 'de la sección' }}</legend>
    <__PREFIX__-store-color-select [inputId]="inputId('color-background')" label="Fondo" [place]="section().type === 'header' ? 'header' : 'sections'" autoLabel="El de la tienda" [value]="section().colors?.background" (valueChange)="design.setSectionColor(section().id, 'background', $event)" />
    <__PREFIX__-store-color-select [inputId]="inputId('color-primary')" label="Principal" place="primary" autoLabel="El de la tienda" [value]="section().colors?.primary" (valueChange)="design.setSectionColor(section().id, 'primary', $event)" />
    <__PREFIX__-store-color-select [inputId]="inputId('color-text')" label="Texto" place="text" autoLabel="El de la tienda" [value]="section().colors?.text" (valueChange)="design.setSectionColor(section().id, 'text', $event)" />
    <__PREFIX__-store-color-select [inputId]="inputId('color-border')" label="Borde" place="border" autoLabel="El de la tienda" [value]="section().colors?.border" (valueChange)="design.setSectionColor(section().id, 'border', $event)" />
  </fieldset>
</div>
