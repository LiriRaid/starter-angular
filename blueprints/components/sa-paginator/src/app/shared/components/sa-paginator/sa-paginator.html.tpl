<div class="sa-paginator flex flex-wrap items-center justify-end gap-x-5 gap-y-3">
  <span class="sa-paginator-current text-caption-1-regular"> Mostrando {{ first() }} - {{ last() }} de {{ total() }} {{ itemLabel() }} </span>

  <div class="sa-paginator-pages flex items-center gap-1">
    <button type="button" class="sa-paginator-nav text-caption-1-regular" [disabled]="page() === 0" (click)="pageSelect.emit(1)" aria-label="Primera pagina" saTooltip="Primera pagina">
      <sa-icon name="ChevronsLeft" size="16" color="currentColor" />
    </button>
    <button type="button" class="sa-paginator-nav text-caption-1-regular" [disabled]="page() === 0" (click)="pageSelect.emit(page())" aria-label="Pagina anterior" saTooltip="Pagina anterior">
      <sa-icon name="ChevronLeft" size="16" color="currentColor" />
    </button>

    @for (item of items(); track $index) {
      @if (item === 'ellipsis') {
        <span class="sa-paginator-ellipsis text-caption-1-regular">…</span>
      } @else {
        <button type="button" class="sa-paginator-page text-caption-1-regular" [class.is-active]="item === page() + 1" [attr.aria-current]="item === page() + 1 ? 'page' : null" (click)="pageSelect.emit(item)">
          {{ item }}
        </button>
      }
    }

    <button type="button" class="sa-paginator-nav text-caption-1-regular" [disabled]="page() === totalPages() - 1" (click)="pageSelect.emit(page() + 2)" aria-label="Pagina siguiente" saTooltip="Pagina siguiente">
      <sa-icon name="ChevronRight" size="16" color="currentColor" />
    </button>
    <button type="button" class="sa-paginator-nav text-caption-1-regular" [disabled]="page() === totalPages() - 1" (click)="pageSelect.emit(totalPages())" aria-label="Ultima pagina" saTooltip="Ultima pagina">
      <sa-icon name="ChevronsRight" size="16" color="currentColor" />
    </button>
  </div>

  @if (options().length) {
    <sa-select variant="compact" [options]="options()" [ngModel]="pageSize()" (ngModelChange)="pageSizeChange.emit($event)" class="sa-paginator-rpp-dropdown text-caption-1-regular" aria-label="Filas por pagina" />
  }
</div>
