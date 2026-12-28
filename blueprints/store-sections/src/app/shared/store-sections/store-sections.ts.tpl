import {
  ChangeDetectionStrategy,
  Component,
  DOCUMENT,
  DestroyRef,
  ViewEncapsulation,
  afterNextRender,
  computed,
  inject,
  input,
  output,
  signal,
} from '@angular/core';
import { Router } from '@angular/router';

import {
  sectionSizeVariables,
  type ImageFocus,
  type StoreSection,
} from '@shared/store-design/store-design';
import {
  FACTORY_STORE_LOOK,
  sectionVariables,
  storeVariables,
  bothModeVariables,
  type StoreLook,
  type StoreMode,
} from '@shared/store-design/store-theme';
import { scrollStoreToTop } from '@shared/utils/scroll-store-to-top';

import { brandFontOf } from './store-brand-font';
import { StoreAnimate } from './store-animate';
import { StoreFirst } from './store-image';
import { StoreAnnouncementSection } from './store-announcement-section';
import { StoreBenefitsSection } from './store-benefits-section';
import { StoreCarouselSection } from './store-carousel-section';
import { StoreCatalogSection } from './store-catalog-section';
import { StoreCollectionListSection } from './store-collection-list-section';
import { StoreContactSection } from './store-contact-section';
import { StoreFaqSection } from './store-faq-section';
import { StoreFeaturedProductSection } from './store-featured-product-section';
import { StoreFooterSection } from './store-footer-section';
import { StoreFourImagesSection } from './store-four-images-section';
import { StoreGallerySection } from './store-gallery-section';
import { StoreHeaderSection } from './store-header-section';
import { StoreImageBannerSection } from './store-image-banner-section';
import { StoreImageWithTextSection } from './store-image-with-text-section';
import { StoreMulticolumnSection } from './store-multicolumn-section';
import { StoreProductCarouselSection } from './store-product-carousel-section';
import { StoreShopSection } from './store-shop-section';
import { StoreSplitBannerSection } from './store-split-banner-section';
import { StoreTextSection } from './store-text-section';
import { StoreTimelineSection } from './store-timeline-section';
import { StoreTwoImagesSection } from './store-two-images-section';

const INTERACTION_EVENTS = [
  'pointerdown',
  'pointerover',
  'wheel',
  'touchstart',
  'keydown',
  'scroll',
] as const;

/** Una sección visible con los colores y los tamaños con que se pinta. */
interface PaintedSection {
  readonly section: StoreSection;
  readonly filled: boolean;
  /** De borde a borde de la página. */
  readonly full: boolean;
  /** De ancho completo y sin separación con lo de arriba, o con lo de abajo. */
  readonly flushTop: boolean;
  readonly flushBottom: boolean;
  /** Cómo llega al desplazarse hasta ella. */
  readonly animation: string;
  readonly variables: Record<string, string>;
  /** Los roles con tamaño propio en móvil, separados por espacios; el CSS los cambia en un ancho angosto. */
  readonly mobileSizes: string | null;
  /** La primera sección tras el header: se hidrata de una vez, sin esperar a que se vea. */
  readonly eager: boolean;
}

const MODES = ['light', 'dark'] as const;

/**
 * En la tienda viajan los colores de los dos modos (`--light-store-*` y `--dark-store-*`) y `store-modes.css` elige con
 * `:root.dark`: el HTML del servidor ya se ve bien en cualquiera de los dos antes de que cargue la aplicación. La vista
 * previa pinta solo el modo que se está mirando.
 */
function byMode(live: boolean, look: StoreLook, paint: (look: StoreLook) => Record<string, string>): Record<string, string> {
  return live ? bothModeVariables(look, paint) : paint(look);
}

/**
 * La portada de la tienda: las secciones visibles en orden, cada una con sus colores. La dibujan la tienda y la vista
 * previa del backoffice, así lo que se ve al editar es lo que muestra la tienda.
 *
 * El header se dibuja con la página. Cada otro tipo va en su propio `@defer`, así su código es un archivo aparte: en la
 * tienda llega en el HTML del servidor y se hidrata al entrar en pantalla (la primera sección, de una vez), y el
 * navegador lo pide antes, cuando el visitante interactúa por primera vez. Dibujado en el navegador, cada uno se pide en
 * cuanto el navegador queda libre, y en la vista previa, al momento. Un tipo que este código no conoce no se dibuja.
 *
 * Cada sección es un contenedor (`store-section`): su aspecto de móvil depende de su propio ancho, no del de la ventana.
 */
@Component({
  selector: '__PREFIX__-store-sections',
  imports: [
    StoreAnimate,
    StoreFirst,
    StoreAnnouncementSection,
    StoreBenefitsSection,
    StoreContactSection,
    StoreFaqSection,
    StoreFooterSection,
    StoreCarouselSection,
    StoreCatalogSection,
    StoreCollectionListSection,
    StoreFeaturedProductSection,
    StoreFourImagesSection,
    StoreGallerySection,
    StoreHeaderSection,
    StoreImageBannerSection,
    StoreImageWithTextSection,
    StoreMulticolumnSection,
    StoreProductCarouselSection,
    StoreShopSection,
    StoreSplitBannerSection,
    StoreTextSection,
    StoreTimelineSection,
    StoreTwoImagesSection,
  ],
  templateUrl: './store-sections.html',
  styleUrls: ['./store-modes.css', './store-tokens.css', './store-sections.css', './store-layout.css', './store-motion.css'],
  // Las clases `store-*` son de todas las secciones: se cargan una vez con la portada y no salen de ella.
  encapsulation: ViewEncapsulation.None,
  host: { class: 'store-sections', '[attr.data-preview-device]': 'preview() ? previewDevice() : null', '(click)': 'onClick($event)' },
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreSections {
  readonly sections = input.required<readonly StoreSection[]>();
  /** Los colores con que se pinta; sin ellos, los de fábrica en claro. */
  readonly look = input<StoreLook>(FACTORY_STORE_LOOK);
  /** En una vista previa los enlaces no llevan a ningún lado; en la tienda, uno propio (`/ruta`) cambia de página sin recargarla. */
  readonly preview = input(false);
  readonly previewDevice = input<'desktop' | 'mobile'>('desktop');
  readonly previewPath = input('/home');
  readonly previewNavigate = output<string>();
  readonly imageFramingChange = output<{
    readonly sectionId: string;
    readonly image: string;
    readonly device: 'desktop' | 'mobile';
    readonly focus: ImageFocus;
  }>();

  /** Se pulsó el botón del header que cambia entre claro y oscuro. */
  readonly modeChange = output<StoreMode>();
  /** Un visitante envió su correo desde el boletín; la app decide cómo suscribirlo. */
  readonly newsletterSubscribe = output<string>();
  /** La aplicación decide cómo agregar el producto de la sección al carrito. */
  readonly addToCart = output<StoreSection>();

  /** La letra del nombre, para el header y el pie que vayan juntos. */
  protected readonly brandFont = computed(() => brandFontOf(this.sections()));
  protected readonly pageStyle = computed(() => byMode(!this.preview(), this.look(), storeVariables));
  protected readonly painted = computed<PaintedSection[]>(() => {
    // El chat flota: no es un bloque de la página.
    const visible = this.sections().filter((section) => section.visible && section.type !== 'chat');
    const first = visible.find((section) => section.type !== 'header');
    return visible.map((section) => {
      const look = this.look();
      // En la tienda la sección es «con fondo» si lo es en algún modo: así no cambia de tamaño al cambiar de modo.
      const filled = this.preview() ? sectionVariables(look, section).filled : MODES.some((mode) => sectionVariables({ ...look, mode }, section).filled);
      const variables = byMode(!this.preview(), look, (each) => sectionVariables(each, section).variables);
      return {
        section,
        eager: section === first,
        filled,
        full: section.settings['width'] === 'full',
        flushTop: section.settings['width'] === 'full' && section.settings['spaceTop'] === false,
        flushBottom: section.settings['width'] === 'full' && section.settings['spaceBottom'] === false,
        animation: String(section.settings['animation'] ?? 'none'),
        variables: { ...variables, ...sectionSizeVariables(section) },
        mobileSizes: Object.keys(section.mobileSizes ?? {}).join(' ') || null,
      };
    });
  });

  /** El visitante ya hizo algo: desde entonces se piden por adelantado las secciones que faltan. */
  protected readonly interacted = signal(false);

  private readonly router = inject(Router, { optional: true });
  private readonly doc = inject(DOCUMENT);

  constructor() {
    const destroyRef = inject(DestroyRef);
    afterNextRender(() => {
      const stopListening = (): void => {
        for (const name of INTERACTION_EVENTS) window.removeEventListener(name, onFirstInteraction);
      };
      const onFirstInteraction = (): void => {
        this.interacted.set(true);
        stopListening();
      };
      for (const name of INTERACTION_EVENTS)
        window.addEventListener(name, onFirstInteraction, { once: true, passive: true });
      destroyRef.onDestroy(stopListening);
    });
  }

  protected onClick(event: MouseEvent): void {
    const link = event.target instanceof Element ? event.target.closest('a') : null;
    if (!link) return;
    if (this.preview()) {
      const href = link.getAttribute('href') ?? '';
      event.preventDefault();
      if (href.startsWith('/') && !href.startsWith('//')) this.previewNavigate.emit(href);
      return;
    }
    // Un clic que abre otra pestaña, o un enlace a otro sitio, se deja al navegador.
    const href = link.getAttribute('href') ?? '';
    const own =
      href.startsWith('/') &&
      !href.startsWith('//') &&
      !link.target &&
      !link.hasAttribute('download');
    if (
      !own ||
      !this.router ||
      event.button !== 0 ||
      event.ctrlKey ||
      event.metaKey ||
      event.shiftKey ||
      event.altKey
    )
      return;
    event.preventDefault();
    const scrollHome = (): void => {
      const reduced = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
      scrollStoreToTop(this.doc, reduced ? 'auto' : 'smooth');
    };
    if (['/', '/home'].includes(href) && ['/', '/home'].includes(this.router.url.split(/[?#]/, 1)[0] || '/')) {
      scrollHome();
      return;
    }
    void this.router.navigateByUrl(href).then((navigated) => {
      if (navigated) scrollHome();
    });
  }
}
