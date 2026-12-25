<div
  cdkDropList
  class="sa-reorder-list"
  [class]="styleClass()"
  (cdkDropListDropped)="onDrop($event)"
>
  @for (item of items(); track trackItem(item); let i = $index) {
    <div cdkDrag class="sa-reorder-item" [class.has-handle]="handle()">
      @if (handle()) {
        <button
          type="button"
          cdkDragHandle
          class="sa-reorder-handle"
          aria-keyshortcuts="ArrowUp ArrowDown"
          [attr.aria-label]="'Reordenar elemento ' + (i + 1) + ' (flechas arriba y abajo)'"
          (keydown)="onHandleKey(i, $event)" [saTooltip]="'Reordenar elemento ' + (i + 1) + ' (flechas arriba y abajo)'">
          <sa-icon name="GripVertical" size="14" />
        </button>
      }
      <ng-container
        [ngTemplateOutlet]="itemTemplate()"
        [ngTemplateOutletContext]="{ $implicit: item, index: i }"
      />
    </div>
  }
</div>
