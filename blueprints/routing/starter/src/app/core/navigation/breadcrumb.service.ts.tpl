import { Injectable, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { NavigationEnd, Router } from '@angular/router';
import { filter } from 'rxjs';
import type { BreadcrumbItem } from './breadcrumb.types';
import { NAV_TREE_TOKEN } from './navigation.tokens';
import { buildBreadcrumbs } from './navigation.utils';

/** Las migas de pan de la URL actual, construidas a partir del árbol de navegación. */
@Injectable()
export class BreadcrumbService {
  private readonly router = inject(Router);
  private readonly tree = inject(NAV_TREE_TOKEN);
  private readonly url = signal(this.router.url);

  readonly breadcrumbs = computed<BreadcrumbItem[]>(() => buildBreadcrumbs(this.tree, this.url()));

  constructor() {
    this.router.events
      .pipe(
        filter((event): event is NavigationEnd => event instanceof NavigationEnd),
        takeUntilDestroyed(),
      )
      .subscribe((event) => this.url.set(event.urlAfterRedirects));
  }
}
