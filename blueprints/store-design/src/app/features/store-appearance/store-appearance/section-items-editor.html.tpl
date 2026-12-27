<sa-modal [(visible)]="visible" [title]="title()" titleIcon="Edit" width="min(94vw, 120rem)" [closable]="uploads() === 0">
  <div class="store-items grid min-w-0 grid-cols-1 gap-5 md:grid-cols-[minmax(0,26rem)_minmax(0,1fr)]" data-items-editor>
    <div class="store-items-list flex min-w-0 flex-col gap-3">
      <p class="text-caption-2-regular text-(--app-text-muted)">Arrastra cada {{ field().itemLabel.toLowerCase() }} por su asa para cambiar su lugar, o enfoca el asa y usa las flechas.</p>
      @for (item of items(); track $index; let index = $index) {
        <div class="store-section-slot relative flex min-w-0" [attr.data-item-index]="index" [class.is-dragging]="drag.draggingId() === '' + index" [draggable]="drag.armedId() === '' + index" (dragstart)="onDragStart(index, $event)" (dragover)="drag.onDragOver('' + index, $event)" (dragleave)="drag.onDragLeave('' + index)" (drop)="onDrop(index, $event)" (dragend)="drag.onDragEnd($event)">
          @if (drag.dragOverId() === '' + index && drag.draggingId() !== '' + index) {
            <div class="store-section-drop-line" [class.store-section-drop-line--after]="drag.dragOverPosition() === 'after'"></div>
          }

          <article data-drag-ghost class="store-section-card relative flex w-full flex-col gap-3 rounded-2xl border border-(--app-border-color) bg-(--app-panel-bg) py-3 pr-3 pl-5">
            <button sa-button type="button" class="store-section-grip" [disabled]="uploads() > 0" (mousedown)="drag.armHandle('' + index, $event)" (mouseup)="drag.disarm($event)" (keydown)="onGripKey(index, $event)" aria-keyshortcuts="ArrowUp ArrowDown" [attr.aria-label]="'Reordenar ' + field().itemLabel.toLowerCase() + ' ' + (index + 1) + ' (flechas arriba y abajo)'" [saTooltip]="'Reordenar ' + field().itemLabel.toLowerCase() + ' ' + (index + 1) + ' (flechas arriba y abajo)'">
              <sa-icon name="GripVertical" size="14" />
            </button>

            <div class="flex items-center justify-between gap-2">
              <span class="text-caption-1-bold text-(--app-text-color)">{{ field().itemLabel }} {{ index + 1 }}</span>
              @if (items().length > field().min) {
                <sa-button variant="text" severity="danger" size="xsmall" icon="Trash2" iconSize="14" [ariaLabel]="'Quitar ' + field().itemLabel.toLowerCase() + ' ' + (index + 1)" [disabled]="uploads() > 0" (onClick)="removeItem(index)" />
              }
            </div>

            @for (itemField of field().fields; track itemField.key) {
              @if (itemField.kind === 'image') {
                <__PREFIX__-image-field [folder]="mediaFolder()" [inputId]="inputId(index, itemField.key)" [label]="itemField.label" [value]="item[itemField.key] ?? ''" [showNotice]="index === firstTemporary()" (valueChange)="setItem(index, itemField.key, $event)" (uploadingChange)="onUploading($event)" />
              } @else if (itemField.kind === 'select') {
                <sa-select [inputId]="inputId(index, itemField.key)" [label]="itemField.label" variant="on" [options]="itemField.options" optionLabel="label" optionValue="value" [searchable]="false" [ngModel]="item[itemField.key] ?? ''" (ngModelChange)="setItem(index, itemField.key, $event)" />
              } @else if (isPageTarget(itemField)) {
                <div data-section-target>
                  <sa-select [inputId]="inputId(index, itemField.key)" label="Página de destino" variant="on" [options]="pageTargets()" optionLabel="label" optionValue="value" [searchable]="false" [preferBelow]="true" [ngModel]="targetValue(item[itemField.key] ?? '')" (ngModelChange)="setItem(index, itemField.key, $event)" />
                  @if (itemField.hint) {
                    <p class="mt-1 text-caption-2-regular text-(--app-text-subtle)">
                      {{ itemField.hint }}
                    </p>
                  }
                </div>
              } @else if (itemField.kind === 'link') {
                <__PREFIX__-link-field [inputId]="inputId(index, itemField.key)" [label]="itemField.label" [hint]="itemField.hint" [value]="item[itemField.key] ?? ''" (valueChange)="setItem(index, itemField.key, $event)" />
              } @else if (itemField.kind === 'textarea') {
                <sa-textarea [inputId]="inputId(index, itemField.key)" [label]="itemField.label" variant="on" [rows]="3" [value]="item[itemField.key] ?? ''" (valueChange)="setItem(index, itemField.key, $event)" />
              } @else {
                <sa-input [inputId]="inputId(index, itemField.key)" [label]="itemField.label" variant="on" [value]="item[itemField.key] ?? ''" (valueChange)="setItem(index, itemField.key, $event)" />
              }
            }
          </article>
        </div>
      }
      @if (items().length < field().max) {
        <sa-button class="self-start" variant="dashed" size="small" icon="Plus" iconSize="14" [disabled]="!canAddItem()" [label]="'Agregar ' + field().itemLabel.toLowerCase()" (onClick)="addItem()" />
      }
    </div>

    <div class="store-items-preview flex min-w-0 flex-col gap-3" data-items-preview>
      <span class="flex items-center gap-1.5 text-caption-1-bold text-(--app-text-color)">
        <sa-icon name="Eye" size="14" color="var(--app-text-subtle)" />
        Vista previa de la sección
      </span>
      <div class="store-items-frame" [style.--app-scrollbar-thumb]="previewScrollbar()" [style.color-scheme]="look().mode" [style.background-color]="previewBackground()">
        <__PREFIX__-store-preview [sections]="previewSections()" [navigable]="section().type === 'header'" [look]="look()" (modeChange)="showMode($event)" />
      </div>
    </div>
  </div>
</sa-modal>
