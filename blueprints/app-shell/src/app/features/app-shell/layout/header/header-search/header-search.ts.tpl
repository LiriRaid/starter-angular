import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { FormControl } from '@angular/forms';
import { Router } from '@angular/router';

import { SaSearch, type SaSearchResult } from '@shared/components';
import { APP_SEARCH_SOURCE } from '../../../providers/app-search.providers';

/**
 * El buscador del header de los layouts compactos, que lo muestran en lugar del breadcrumb: los resultados salen de
 * `APP_SEARCH_SOURCE` (por defecto, las páginas de la navegación) y lleva a la que se elige.
 */
@Component({
  selector: '__PREFIX__-header-search',
  imports: [SaSearch],
  templateUrl: './header-search.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class HeaderSearch {
  private readonly router = inject(Router);

  readonly control = new FormControl<string>('');
  protected readonly source = inject(APP_SEARCH_SOURCE);

  protected go(result: SaSearchResult): void {
    if (result.link) void this.router.navigateByUrl(result.link);
  }
}
