<sa-modal [(visible)]="visible" [title]="title()" titleIcon="Tag" width="min(94vw, 120rem)">
  <div
    class="store-items grid min-w-0 grid-cols-1 gap-5 md:grid-cols-[minmax(0,26rem)_minmax(0,1fr)]"
    data-products-editor
  >
    <div class="store-items-list flex min-w-0 flex-col gap-3">
      @if (shown(); as shown) {
        <p class="text-caption-2-regular text-(--app-text-muted)">
          Estas son los productos que salen. Cambian solas según «Productos» y «Cantidad»; su foto, nombre y precio se editan en
          Productos.
        </p>
        @for (garment of shown; track garment.id) {
          <article
            data-shown-product
            class="flex min-w-0 shrink-0 items-center gap-3 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-3"
          >
            @if (garment.images[0]) {
              <img [src]="garment.images[0]" alt="" loading="lazy" class="size-16 shrink-0 rounded-lg object-cover" />
            } @else {
              <span class="flex size-16 shrink-0 items-center justify-center rounded-lg border border-(--app-border-color)">
                <sa-icon name="Image" size="20" />
              </span>
            }
            <span class="flex min-w-0 flex-col gap-0.5">
              <span class="truncate text-caption-1-bold text-(--app-text-color)">{{ garment.name }}</span>
              <span class="text-caption-2-regular text-(--app-text-muted)">{{ price(garment.price) }}</span>
            </span>
          </article>
        } @empty {
          <p class="text-caption-1-bold text-(--app-text-color)">{{ emptyReason() }}</p>
        }
      } @else {
        <p class="text-caption-2-regular text-(--app-text-muted)">
          Edita la imagen, el nombre y el precio de cada producto de muestra.
        </p>
        @for (product of products(); track $index; let index = $index) {
          <div
            class="store-section-slot relative flex min-w-0"
            [attr.data-product-index]="index"
            [class.is-dragging]="drag.draggingId() === '' + index"
            [draggable]="drag.armedId() === '' + index"
            (dragstart)="onDragStart(index, $event)"
            (dragover)="drag.onDragOver('' + index, $event)"
            (dragleave)="drag.onDragLeave('' + index)"
            (drop)="onDrop(index, $event)"
            (dragend)="drag.onDragEnd($event)"
          >
            @if (drag.dragOverId() === '' + index && drag.draggingId() !== '' + index) {
              <div
                class="store-section-drop-line"
                [class.store-section-drop-line--after]="drag.dragOverPosition() === 'after'"
              ></div>
            }
          <article
            data-drag-ghost
            class="store-section-card relative flex w-full min-w-0 flex-col gap-3 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) py-3 pr-3 pl-5"
          >
            <button sa-button
              type="button"
              class="store-section-grip"
              [disabled]="uploads() > 0"
              (mousedown)="drag.armHandle('' + index, $event)"
              (mouseup)="drag.disarm($event)"
              (keydown)="onGripKey(index, $event)"
              aria-keyshortcuts="ArrowUp ArrowDown"
              [attr.aria-label]="'Reordenar producto ' + (index + 1) + ' (flechas arriba y abajo)'" [saTooltip]="'Reordenar producto ' + (index + 1) + ' (flechas arriba y abajo)'">
              <sa-icon name="GripVertical" size="14" />
            </button>
            <span class="text-caption-1-bold text-(--app-text-color)">Producto {{ index + 1 }}</span>
            <__PREFIX__-image-field
              [inputId]="inputId(index, 'imageUrl')"
              label="Imagen"
              [value]="product['imageUrl'] ?? ''"
              (valueChange)="setProduct(index, 'imageUrl', $event)"
              (uploadingChange)="onUploading($event)"
            />
            <sa-input
              [inputId]="inputId(index, 'name')"
              label="Nombre"
              variant="on"
              [value]="product['name'] ?? ''"
              (valueChange)="setProduct(index, 'name', $event)"
            />
            <sa-input
              [inputId]="inputId(index, 'price')"
              type="number"
              label="Precio"
              variant="on"
              [min]="0"
              [step]="0.01"
              [currencySymbol]="currencySymbol"
              [value]="product['price'] ?? ''"
              (valueChange)="setProduct(index, 'price', $event)"
            />
          </article>
          </div>
        }
      }
    </div>
    <div class="store-items-preview flex min-w-0 flex-col gap-3" data-products-preview>
      <span class="text-caption-1-bold text-(--app-text-color)">Vista previa de la sección</span>
      <div class="store-items-frame">
        <__PREFIX__-store-preview [sections]="previewSections()" [look]="look()" />
      </div>
    </div>
  </div>
</sa-modal>
