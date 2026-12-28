<sa-modal
  [visible]="request() !== null"
  (visibleChange)="$event || answer(false)"
  [title]="replacing() ? 'Ya existe una imagen con ese nombre' : 'Esta imagen ya está en la biblioteca'"
  width="min(92vw, 28rem)"
  [draggable]="false"
  [resizable]="false"
  showFooter
>
  @if (request(); as current) {
    <div class="flex items-start gap-3">
      <img class="size-20 shrink-0 rounded-lg border border-(--app-border-color) object-cover" [src]="current.asset.url" [alt]="current.asset.name" />
      @if (replacing()) {
        <p class="text-caption-1-regular text-(--app-text-color)">
          Ya existe una imagen llamada «{{ current.asset.name }}» en esta carpeta, y esta es distinta. Si la reemplazas, la nueva ocupa su lugar y la anterior se borra cuando ninguna sección la use.
        </p>
      } @else {
        <p class="text-caption-1-regular text-(--app-text-color)">
          Es la misma imagen que «{{ current.asset.name }}». No se vuelve a guardar: puedes usar la que ya está.
        </p>
      }
    </div>
  }
  <div modal-footer class="flex flex-wrap justify-end gap-2">
    <sa-button variant="outlined" size="small" icon="X" label="Cancelar" (onClick)="answer(false)" />
    <sa-button size="small" [icon]="replacing() ? 'Refresh' : 'Check'" [label]="replacing() ? 'Reemplazar' : 'Usar la existente'" (onClick)="answer(true)" />
  </div>
</sa-modal>
