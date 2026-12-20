<sa-modal [(visible)]="visible" [title]="title()" titleIcon="Tag" width="min(94vw, 120rem)">
  <div class="grid min-w-0 grid-cols-1 gap-5 md:grid-cols-[minmax(0,26rem)_minmax(0,1fr)]" data-products-editor>
    <div class="flex min-w-0 flex-col gap-3">
      <p class="text-caption-2-regular text-(--app-text-muted)">Edita la imagen, el nombre y el precio de cada producto de muestra.</p>
      @for (product of products(); track $index; let index = $index) {
        <article class="flex min-w-0 flex-col gap-3 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-3" [attr.data-product-index]="index">
          <span class="text-caption-1-bold text-(--app-text-color)">Producto {{ index + 1 }}</span>
          <__PREFIX__-image-field [inputId]="inputId(index, 'imageUrl')" label="Imagen" [value]="product['imageUrl'] ?? ''" (valueChange)="setProduct(index, 'imageUrl', $event)" />
          <sa-input [inputId]="inputId(index, 'name')" label="Nombre" variant="on" [value]="product['name'] ?? ''" (valueChange)="setProduct(index, 'name', $event)" />
          <sa-input [inputId]="inputId(index, 'price')" type="number" label="Precio" variant="on" [min]="0" [step]="0.01" [value]="product['price'] ?? ''" (valueChange)="setProduct(index, 'price', $event)" />
        </article>
      }
    </div>
    <div class="flex min-w-0 flex-col gap-3" data-products-preview>
      <span class="text-caption-1-bold text-(--app-text-color)">Vista previa de la sección</span>
      <div class="store-items-frame sa-scroll-inset">
        <__PREFIX__-store-preview [sections]="previewSections()" [look]="look()" />
      </div>
    </div>
  </div>
</sa-modal>
