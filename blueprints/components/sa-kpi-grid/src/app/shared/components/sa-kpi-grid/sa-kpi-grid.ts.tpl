import { ChangeDetectionStrategy, Component, ViewEncapsulation, booleanAttribute, input } from '@angular/core';

import { SaIcon } from '../sa-icon/sa-icon';
import { SaSkeletonRegion } from '../sa-skeleton-region/sa-skeleton-region';

export interface SaKpi {
  /** Para señalar una tarjeta concreta (`data-kpi`). */
  readonly id?: string;
  readonly label: string;
  readonly value: string | number;
  readonly meta: string;
  /** El detalle sale de los datos; si no, es un texto fijo y se ve también mientras carga. */
  readonly live?: boolean;
  readonly icon: string;
}

/** Los indicadores de una pantalla: una tarjeta por cada cifra, con su detalle. Mientras cargan, son barras la cifra y el detalle que sale de los datos. */
@Component({
  selector: 'sa-kpi-grid',
  imports: [SaIcon, SaSkeletonRegion],
  template: `
    <div class="admin-kpi-grid" [saSkeletonRegion]="loading()">
      @for (kpi of items(); track kpi.label) {
        <article class="admin-kpi-card flex min-w-0 items-center justify-between gap-3" data-sk-row [attr.data-kpi]="kpi.id">
          <div class="flex min-w-0 flex-1 flex-col gap-0.5">
            <span class="truncate text-caption-2-bold uppercase tracking-wider text-(--app-text-subtle)">{{ kpi.label }}</span>
            <span class="truncate text-body-1-bold text-(--app-text-color)" data-sk-dynamic>{{ kpi.value }}</span>
            <span class="truncate text-caption-2-regular text-(--app-text-muted)" [attr.data-sk-dynamic]="kpi.live ? '' : null">{{ kpi.meta }}</span>
          </div>
          <span class="admin-kpi-icon" aria-hidden="true"><sa-icon [name]="kpi.icon" size="18" /></span>
        </article>
      }
    </div>
  `,
  styleUrl: './sa-kpi-grid.css',
  // Sus clases las usa también la pantalla (la barra de filtros): el estilo no se encierra en el componente.
  encapsulation: ViewEncapsulation.None,
  host: { class: 'block min-w-0' },
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SaKpiGrid {
  readonly items = input.required<readonly SaKpi[]>();
  readonly loading = input(false, { transform: booleanAttribute });
}
