import { ChangeDetectionStrategy, Component, ViewEncapsulation, computed, input, output } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { SaIcon } from '../sa-icon/sa-icon';
import { SaSelect } from '../sa-select/sa-select';
import { buildPageItems } from './page-items';
import { SaTooltip } from '../sa-tooltip/sa-tooltip.directive';

/** Qué registros se ven, las páginas y, si hay de dónde elegir, cuántos por página. No pagina: pide la página y quien lo usa la muestra. */
@Component({
  selector: 'sa-paginator',
  standalone: true,
  imports: [FormsModule, SaIcon, SaSelect, SaTooltip],
  templateUrl: './sa-paginator.html',
  styleUrl: './sa-paginator.css',
  encapsulation: ViewEncapsulation.None,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SaPaginator {
  /** La página que se ve, desde 0. */
  readonly page = input.required<number>();
  readonly pageSize = input.required<number>();
  readonly total = input.required<number>();
  /** El último registro que se ve, cuando no es el que sale de la página y su tamaño (datos que llegan por partes). */
  readonly end = input<number | null>(null);
  readonly itemLabel = input('registros');
  /** Las cantidades por página que se ofrecen; sin ninguna, no sale el selector. */
  readonly pageSizeOptions = input<readonly number[]>([]);

  /** La página pedida, desde 1. */
  readonly pageSelect = output<number>();
  readonly pageSizeChange = output<number>();

  protected readonly totalPages = computed(() => Math.max(1, Math.ceil(this.total() / this.pageSize())));
  protected readonly first = computed(() => (this.total() === 0 ? 0 : this.page() * this.pageSize() + 1));
  protected readonly last = computed(() => this.end() ?? Math.min((this.page() + 1) * this.pageSize(), this.total()));
  protected readonly items = computed(() => buildPageItems(this.page() + 1, this.totalPages()));
  protected readonly options = computed(() => [...this.pageSizeOptions()]);
}
