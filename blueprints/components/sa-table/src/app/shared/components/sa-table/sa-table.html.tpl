<div class="sa-table-container" [saSkeletonRegion]="inPlace() && loading()">
  <table class="sa-table" [style.min-width]="tableMinWidth()">
    <thead class="sa-table-head">
      <tr>
        @if (selectable()) {
          <th class="sa-table-checkbox-th" style="width: 3rem; min-width: 3rem">
            <sa-checkbox ariaLabel="Seleccionar todos" [ngModel]="allPageSelected()" [indeterminate]="somePageSelected()" (ngModelChange)="toggleSelectAll()" />
          </th>
        }
        @for (column of columns(); track column.field) {
          <th [class]="headerClass(column)" [style.width]="column.width">{{ column.header }}</th>
        }
        @if (showExpandColumn()) {
          <th class="p-2" style="width: 3.5rem"></th>
        }
      </tr>
    </thead>

    <tbody class="sa-table-body">
      @if (displayValue().length === 0) {
        <tr class="sa-table-empty-row">
          <td [attr.colspan]="totalColspan()" class="px-4 py-12 text-center text-body-2-regular text-(--app-text-muted)">
            {{ emptyMessage() }}
          </td>
        </tr>
      }

      @for (row of displayValue(); track rowTrackByFn()($index, row)) {
        <tr class="transition-colors" [attr.data-sk-row]="inPlace() ? '' : null" [attr.inert]="inPlace() && loading() ? '' : null" [class.cursor-pointer]="!loading() && clickableRows()" [class.sa-row--expanded]="expandable() && isExpanded(row)" [ngClass]="!loading() && rowClass() ? rowClass()!(row) : ''" (click)="onRowClick(row, $event)">
          @if (selectable()) {
            <td class="sa-table-checkbox-td" style="width: 3rem; min-width: 3rem" (click)="$event.stopPropagation()">
              @if (loading() && !inPlace()) {
                <div class="flex items-center justify-center">
                  <sa-skeleton shape="circle" size="1.25rem" />
                </div>
              } @else {
                <span class="inline-flex" [attr.data-sk-dynamic]="loading() ? '' : null" data-sk-round><sa-checkbox ariaLabel="Seleccionar fila" [ngModel]="isRowSelected(row)" (ngModelChange)="toggleRowSelection(row)" /></span>
              }
            </td>
          }
          @for (column of columns(); track column.field) {
            <td [class]="cellClass(column)" [style.width]="column.width" [attr.data-field]="column.field" [attr.data-label]="column.header">
              @if (loading() && !inPlace()) {
                @if (skeletonTemplateFor(column.field); as skeletonTemplate) {
                  <ng-container *ngTemplateOutlet="skeletonTemplate" />
                } @else {
                  <sa-skeleton width="70%" textClass="text-caption-1-regular" [align]="column.align ?? 'left'" />
                }
              } @else if (templateFor(column.field); as cellTemplate) {
                <ng-container *ngTemplateOutlet="cellTemplate; context: cellContext(row)" />
              } @else if (inPlace()) {
                <span data-sk-dynamic>{{ resolveField(row, column.field) }}</span>
              } @else {
                {{ resolveField(row, column.field) }}
              }
            </td>
          }
          @if (showExpandColumn()) {
            <td class="sa-table-expand-cell p-2 text-center align-middle" style="width: 3.5rem">
              @if (loading() && !inPlace()) {
                <sa-skeleton shape="circle" size="2rem" align="center" />
              } @else {
                <button type="button" [attr.data-sk-dynamic]="loading() ? '' : null" data-sk-round class="sa-table-chevron inline-flex h-8 w-8 items-center justify-center rounded-full" [attr.aria-label]="expandButtonLabel()" [attr.aria-expanded]="isExpanded(row)" (click)="toggleExpand(row); $event.stopPropagation()" [saTooltip]="expandButtonLabel()">
                  <sa-icon name="ChevronDown" size="18" color="var(--app-text-subtle)" class="transition-transform duration-200" [class.rotate-180]="isExpanded(row)" />
                </button>
              }
            </td>
          }
        </tr>

        @if (expandable() && !loading()) {
          <tr class="sa-table-expansion" [class.is-open]="isExpanded(row)">
            <td [attr.colspan]="totalColspan()">
              <div class="sa-table-expansion-grid">
                <div class="sa-table-expansion-clip" [attr.inert]="isExpanded(row) ? null : ''">
                  <div class="p-4">
                    <ng-container *ngTemplateOutlet="rowExpansionTemplate() ?? null; context: cellContext(row)" />
                  </div>
                </div>
              </div>
            </td>
          </tr>
        }
      }
    </tbody>

    @if (footerTemplate(); as footerTpl) {
      <tfoot class="sa-table-foot">
        <tr>
          <td [attr.colspan]="totalColspan()">
            <ng-container *ngTemplateOutlet="footerTpl; context: { colspan: totalColspan() }" />
          </td>
        </tr>
      </tfoot>
    }
  </table>
</div>

@if (showPaginator()) {
  <!-- Cargando se ve como es, con las cifras que ya se saben, y no se puede pulsar. -->
  <div [attr.inert]="loading() ? '' : null">
    <sa-paginator
      [page]="safePage()"
      [pageSize]="pageSize()"
      [total]="totalRecords()"
      [end]="rangeEnd()"
      [itemLabel]="itemLabel()"
      [pageSizeOptions]="rowsPerPageOptions().length > 1 ? pageOptions() : []"
      (pageSelect)="goToPage($event)"
      (pageSizeChange)="setPageSize($event)"
    />
  </div>
}
