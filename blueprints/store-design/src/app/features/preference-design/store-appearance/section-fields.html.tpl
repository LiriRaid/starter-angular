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
        <fieldset class="flex flex-col gap-3">
          <legend class="mb-2 text-caption-1-bold text-(--app-text-color)">{{ field.label }}</legend>
          @for (item of items(field.key); track $index; let index = $index) {
            <div class="flex flex-col gap-3 rounded-xl border border-(--app-border-color) bg-(--app-panel-muted-bg) p-3">
              <div class="flex items-center justify-between gap-2">
                <span class="text-caption-2-bold text-(--app-text-muted)">{{ field.itemLabel }} {{ index + 1 }}</span>
                @if (items(field.key).length > field.min) {
                  <sa-button variant="text" severity="danger" size="xsmall" icon="Trash2" iconSize="14" [ariaLabel]="'Quitar ' + field.itemLabel.toLowerCase() + ' ' + (index + 1)" (onClick)="removeItem(field, index)" />
                }
              </div>
              @for (itemField of field.fields; track itemField.key) {
                <div class="flex items-end gap-3">
                  @if (itemField.kind === 'image') {
                    <span class="flex size-10 shrink-0 items-center justify-center overflow-hidden rounded-lg border border-(--app-border-color) bg-(--app-panel-bg)">
                      @if (item[itemField.key]) {
                        <img class="size-full object-cover" [src]="item[itemField.key]" alt="" />
                      } @else {
                        <sa-icon name="ImageOff" size="16" color="var(--app-text-subtle)" />
                      }
                    </span>
                  }
                  <sa-input class="min-w-0 flex-1" [inputId]="inputId(field.key, index, itemField.key)" [label]="itemField.label" variant="on" [value]="item[itemField.key] ?? ''" (valueChange)="setItem(field, index, itemField, $event)" />
                </div>
              }
            </div>
          }
          @if (items(field.key).length < field.max) {
            <sa-button class="self-start" variant="dashed" size="small" icon="Plus" iconSize="14" [label]="'Agregar ' + field.itemLabel.toLowerCase()" (onClick)="addItem(field)" />
          }
        </fieldset>
      }
      @default {
        <div class="flex flex-col gap-1">
          <sa-input [inputId]="inputId(field.key)" [label]="field.label" variant="on" [value]="text(field.key)" (valueChange)="set(field.key, $event)" />
          @if (field.kind !== 'image' && field.hint) {
            <span class="text-caption-2-regular text-(--app-text-subtle)">{{ field.hint }}</span>
          }
        </div>
      }
    }
  }
</div>
