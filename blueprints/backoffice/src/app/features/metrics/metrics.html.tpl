<section class="metrics flex min-h-0 flex-1 flex-col gap-5 overflow-y-auto">
  <sa-page-hero eyebrow="General" heading="Métricas" description="Ventas de pedidos aprobados e inventario de hoy.">
    @if (report()) {
      <div hero-actions class="flex flex-wrap gap-2">
        <sa-button size="small" variant="outlined" icon="Eye" label="Vista previa" (onClick)="previewOpen.set(true)" />
        <sa-button size="small" variant="outlined" icon="Download" label="PDF" ariaLabel="Descargar PDF" (onClick)="download('pdf')" />
        <sa-button size="small" variant="outlined" icon="Download" label="Excel" ariaLabel="Descargar Excel" (onClick)="download('excel')" />
      </div>
    }
    @if (canRead()) {
      <sa-kpi-grid [items]="kpis()" [loading]="waiting()" />
    }
  </sa-page-hero>

  @if (!canRead()) {
    <p class="text-caption-1-regular text-(--app-text-muted)">No tienes permiso para ver los reportes.</p>
  } @else {
    <div class="admin-toolbar flex flex-wrap items-end gap-2" role="group" aria-label="Periodo">
      @for (option of presets; track option.id) {
        <sa-button size="xsmall" [variant]="preset() === option.id ? undefined : 'outlined'" [label]="option.label" [attr.aria-pressed]="preset() === option.id" (onClick)="choose(option.id)" />
      }
      @if (preset() === 'custom') {
        <sa-datepicker label="Desde" [ngModel]="range().from" (ngModelChange)="setDate('from', $event)" />
        <sa-datepicker label="Hasta" [ngModel]="range().to" (ngModelChange)="setDate('to', $event)" />
      }
    </div>

    @if (notice()) {
      <p class="text-caption-1-regular text-(--app-text-muted)" role="status">{{ notice() }}</p>
    }
    @if (error()) {
      <div class="flex flex-wrap items-center gap-3">
        <p class="text-caption-1-regular text-(--app-error-color)" role="alert">{{ error() }}</p>
        <sa-button size="xsmall" variant="outlined" label="Reintentar" (onClick)="load()" />
      </div>
    }
    @if (view(); as data) {
      <div class="flex min-w-0 flex-col gap-5" data-metrics [saSkeletonRegion]="waiting()" [class.opacity-60]="loading() && !waiting()">
      @if (data.breakdown) {
        <section class="flex min-w-0 flex-col gap-2" aria-labelledby="metrics-sales">
          <h2 id="metrics-sales" class="text-body-2-bold text-(--app-text-color)">Ventas del periodo</h2>
          <__PREFIX__-report-breakdown [breakdown]="data.breakdown" measure="sales" />
        </section>
        @if (data.inventory) {
          <section class="flex min-w-0 flex-col gap-2" aria-labelledby="metrics-stock">
            <h2 id="metrics-stock" class="text-body-2-bold text-(--app-text-color)">Inventario de hoy por marca, categoría y tipo</h2>
            <__PREFIX__-report-breakdown [breakdown]="data.breakdown" measure="stock" />
          </section>
        }
      }

      <section class="flex min-w-0 flex-col gap-2 rounded-xl border border-(--app-border-color) p-4" aria-labelledby="metrics-days">
        <div class="flex flex-wrap items-baseline justify-between gap-2">
          <h2 id="metrics-days" class="text-body-2-bold text-(--app-text-color)">Ventas por día</h2>
          <p class="text-caption-2-regular text-(--app-text-muted)">Mejor día: <span data-sk-dynamic>{{ price(best()) }}</span></p>
        </div>
        <ul class="flex h-40 items-end gap-0.5 border-b border-(--app-border-color)" [attr.data-sk-dynamic]="waiting() ? '' : null" data-sk-box>
          @for (day of bars(); track day.date) {
            <li class="group flex h-full min-w-0 flex-1 items-end justify-center" data-day tabindex="0" [title]="day.label" [attr.aria-label]="day.label">
              <span class="w-full max-w-8 rounded-t bg-(--sa-primary-color) group-hover:opacity-75 group-focus-visible:opacity-75" [style.height.%]="day.height"></span>
            </li>
          }
        </ul>
        <div class="flex justify-between text-caption-2-regular text-(--app-text-muted)">
          <span>{{ shortDate(loaded().from) }}</span>
          <span>{{ shortDate(loaded().to) }}</span>
        </div>
      </section>

      <div class="grid min-w-0 gap-4 xl:grid-cols-2">
        @if (soldProducts(); as sheet) {
          <section class="flex min-w-0 flex-col gap-2">
            <h2 class="text-body-2-bold text-(--app-text-color)">Productos vendidos</h2>
            <__PREFIX__-report-table [sheet]="sheet" [loading]="waiting()" paged />
          </section>
        }
        @if (statuses(); as sheet) {
          <section class="flex min-w-0 flex-col gap-2">
            <h2 class="text-body-2-bold text-(--app-text-color)">Pedidos creados en el periodo</h2>
            <__PREFIX__-report-table [sheet]="sheet" [loading]="waiting()" paged />
          </section>
        }
      </div>

      @if (inventory()) {
        <section class="flex min-w-0 flex-col gap-2" data-inventory>
          <h2 class="text-body-2-bold text-(--app-text-color)">Inventario de hoy</h2>
          <p class="text-caption-1-regular text-(--app-text-muted)">
            <span data-sk-dynamic>{{ stock().units }}</span> unidades · <span data-sk-dynamic>{{ price(stock().value) }}</span> a precio de venta · <span data-sk-dynamic>{{ stock().inStock }}</span> variantes con stock · <span data-sk-dynamic>{{ stock().low }}</span> con {{ lowStock }} o menos · <span data-sk-dynamic>{{ stock().out }}</span> agotadas
          </p>
          <div class="flex flex-wrap gap-2" role="group" aria-label="Ver variantes">
            @for (filter of stockFilters; track filter) {
              <sa-button size="xsmall" [variant]="stockFilter() === filter ? undefined : 'outlined'" [label]="stockLabels[filter]" [attr.aria-pressed]="stockFilter() === filter" (onClick)="stockFilter.set(filter)" />
            }
          </div>
          @if (inventory(); as sheet) {
            <__PREFIX__-report-table [sheet]="sheet" [loading]="waiting()" paged />
          }
        </section>
      }
      </div>

      <__PREFIX__-report-preview [(visible)]="previewOpen" [sheets]="sheets()" [range]="loaded()" />
    }
  }
</section>
