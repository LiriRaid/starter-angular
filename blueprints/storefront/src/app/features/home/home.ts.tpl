import { NgTemplateOutlet } from '@angular/common';
import { SITE_NAME } from '@shared/storefront/store-site';
import { ActivatedRoute } from '@angular/router';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { pageSections } from '@shared/store-design/store-pages';
import { ChangeDetectionStrategy, Component, DOCUMENT, computed, effect, inject, signal } from '@angular/core';

import { StoreSeo } from '@shared/storefront/store-seo';
import { useStoreScrollbar } from '@shared/storefront/store-scrollbar';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { StoreSections } from '@shared/store-sections/store-sections';
import { SaIcon } from '@shared/components/sa-icon/sa-icon';
import { SaButton } from '@shared/components/sa-button/sa-button';
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';
import { SaAvatar } from '@shared/components/sa-avatar/sa-avatar';
import { bothModeVariables } from '@shared/store-design/store-theme';
import { scrollStoreToTop } from '@shared/utils/scroll-store-to-top';

/** La portada de la tienda: las secciones del diseño publicado, con sus colores y el modo en que se ve. */
// Cámbialos por lo que vendes y dónde: es lo que la gente busca.
const HEADINGS: Readonly<Record<string, string>> = { home: `Tienda en línea ${SITE_NAME}`, store: 'Todos los productos' };

@Component({
  selector: '__PREFIX__-home',
  imports: [NgTemplateOutlet, StoreSections, SaIcon, SaButton, SaNativeButton, SaAvatar],
  templateUrl: './home.html',
  styleUrl: './home.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Home {
  /** El título principal de la portada y de la Tienda, para Google y lectores de pantalla: el diseño no lo lleva. */
  protected readonly heading = computed(() => HEADINGS[this.page()?.id ?? ''] ?? '');
  protected readonly store = inject(StorefrontService);
  private readonly route = inject(ActivatedRoute, { optional: true });
  private readonly document = inject(DOCUMENT);
  private readonly seo = inject(StoreSeo);
  private readonly slug = signal(this.route?.snapshot.paramMap.get('page') ?? 'home');
  protected readonly page = computed(() => this.store.design().pages.find((page) => page.slug === this.slug()));
  protected readonly sections = computed(() => {
    const page = this.page();
    return page ? pageSections(this.store.design(), page.id) : [];
  });
  protected readonly hasSections = computed(() => this.sections().some((section) => section.visible));

  constructor() {
    // La cabecera de la página para Google y para quien comparte el enlace: sigue a la página y a su descripción publicada.
    effect(() => this.seo.apply(this.page()));
    useStoreScrollbar();
    // Cambiar de página parte desde arriba: el scroll es el de `app-root`, no el de la ventana que restaura el router.
    let firstPage = true;
    this.route?.paramMap.pipe(takeUntilDestroyed()).subscribe((params) => {
      this.slug.set(params.get('page') ?? 'home');
      if (!firstPage) scrollStoreToTop(this.document);
      firstPage = false;
    });
  }
  protected readonly pageStyle = computed(() => bothModeVariables(this.store.look()));
  protected readonly retrying = signal(false);

  protected async retry(): Promise<void> {
    if (this.retrying()) return;
    this.retrying.set(true);
    try {
      await this.store.retry();
    } finally {
      this.retrying.set(false);
    }
  }
}
