import { ChangeDetectionStrategy, Component, effect, inject, input, linkedSignal } from '@angular/core';
import { Title } from '@angular/platform-browser';
import { Router } from '@angular/router';

import { StoreBrandView, brandPath } from '@shared/store-sections/store-brand-view';
import { StoreShell } from '@shared/store-shell/store-shell';
import { SITE_NAME } from '@shared/storefront/store-site';
import { StoreSeo } from '@shared/storefront/store-seo';

/** La página de una marca: la dirección dice cuál. */
@Component({
  selector: '__PREFIX__-brand',
  imports: [StoreBrandView, StoreShell],
  template: `
    <__PREFIX__-store-shell [wide]="true">
      <__PREFIX__-store-brand-view [brand]="brand()" (counted)="total.set($event)" (go)="go($event)" />
    </__PREFIX__-store-shell>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Brand {
  /** El nombre de la marca, de la dirección. */
  readonly brand = input.required<string>();

  private readonly router = inject(Router);
  private readonly seo = inject(StoreSeo);
  private readonly title = inject(Title);
  /** Cuántos productos tiene a la venta; `null` mientras no se sabe. */
  protected readonly total = linkedSignal<string, number | null>({ source: () => this.brand(), computation: () => null });

  constructor() {
    effect(() => this.title.setTitle(`${this.brand()} | ${SITE_NAME}`));
    effect(() => {
      const name = this.brand();
      const total = this.total();
      if (total === null) return;
      // Cualquier texto cabe en la dirección: sin productos a la venta no se indexa.
      this.seo.apply(total ? { id: name, name, slug: brandPath(name).slice(1), description: `Productos de ${name} en ${SITE_NAME}.` } : undefined);
    });
  }

  protected go(path: string): void {
    void this.router.navigateByUrl(path);
  }
}
