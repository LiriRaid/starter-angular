import { ChangeDetectionStrategy, Component, computed, input, output } from '@angular/core';

import { sampleImage, type SectionItem, type StoreSection } from '@core/store-design/store-design';
import { DEFAULT_STORE_THEME, sectionVariables, storeVariables, type StoreLook, type StoreMode } from '@core/store-design/store-theme';
import { SaCarousel, SaIcon, SaSiteHeader, SaTimeline, type SaSiteHeaderAction, type SaSiteHeaderLink, type SaTimelineItem } from '@shared/components';
import { StripScroller } from './strip-scroller';

/** Un producto de muestra: la vista previa no tiene catálogo, así que dibuja tarjetas de ejemplo con la cantidad pedida. */
interface SampleProduct {
  readonly name: string;
  readonly price: string;
  readonly image: string;
}

/** Los botones del header, cada uno con el ajuste que lo muestra; el carrito lleva un número de muestra. */
const HEADER_ACTIONS: readonly (SaSiteHeaderAction & { readonly setting: string })[] = [
  { setting: 'showSearch', id: 'search', icon: 'Search', label: 'Buscar' },
  { setting: 'showAccount', id: 'account', icon: 'User', label: 'Tu cuenta' },
  { setting: 'showCart', id: 'cart', icon: 'ShoppingCart', label: 'Carrito', count: 2 },
];

const MODE_ACTION = 'mode';

const FACTORY_LOOK: StoreLook = { theme: DEFAULT_STORE_THEME, mode: 'light', palette: { primary: [], surface: [] } };

const SAMPLE_COLLECTIONS = ['Bolsos', 'Accesorios', 'Papelería', 'Viaje', 'Regalos', 'Hogar'];
const SAMPLE_CATEGORIES = ['Mujer', 'Hombre', 'Niños', 'Ofertas', 'Nuevos', 'Básicos'];

const SAMPLE_NAMES = ['Bolso de cuero', 'Cinturón trenzado', 'Cartera mini', 'Libreta A5', 'Llavero', 'Mochila', 'Tarjetero', 'Agenda'];

/**
 * La portada de la tienda dibujada con el borrador, dentro del backoffice. Es una aproximación de la tienda: la tienda
 * real dibuja las mismas secciones con sus propios componentes, a partir del mismo documento.
 */
@Component({
  selector: '__PREFIX__-store-preview',
  imports: [SaCarousel, SaIcon, SaSiteHeader, SaTimeline, StripScroller],
  templateUrl: './store-preview.html',
  styleUrls: ['./store-preview.css', './store-preview-sections.css', './store-preview-products.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StorePreview {
  readonly sections = input.required<readonly StoreSection[]>();
  readonly mobile = input(false);
  /** Los colores con los que se pinta; sin ellos, los de fábrica. */
  readonly look = input<StoreLook>(FACTORY_LOOK);

  /** Se pulsó el botón del header que cambia entre claro y oscuro. */
  readonly modeChange = output<StoreMode>();

  readonly pageStyle = computed(() => storeVariables(this.look()));
  readonly visible = computed(() =>
    this.sections()
      .filter((section) => section.visible)
      .map((section) => ({ ...section, paint: sectionVariables(this.look(), section) })),
  );

  readonly featuredImage = sampleImage(20, '');

  /** Los hitos de una línea de tiempo, la misma lista mientras no cambian (la línea de tiempo compara por referencia). */
  private readonly timelineItems = new WeakMap<readonly SectionItem[], SaTimelineItem[]>();

  /** Las imágenes de las diapositivas, la misma lista mientras las diapositivas no cambian (el carrusel compara por referencia). */
  private readonly slideImages = new WeakMap<readonly SectionItem[], string[]>();

  text(section: StoreSection, key: string): string {
    const value = section.settings[key];
    return typeof value === 'string' || typeof value === 'number' ? String(value) : '';
  }

  paragraphs(section: StoreSection, key: string): string[] {
    return this.text(section, key)
      .split('\n')
      .filter((line) => line.trim());
  }

  items(section: StoreSection, key: string): readonly SectionItem[] {
    const value = section.settings[key];
    return Array.isArray(value) ? value : [];
  }

  images(section: StoreSection): string[] {
    const slides = this.items(section, 'slides');
    let images = this.slideImages.get(slides);
    if (!images) {
      images = slides.map((slide) => slide['imageUrl'] ?? '').filter(Boolean);
      this.slideImages.set(slides, images);
    }
    return images;
  }

  milestones(section: StoreSection): SaTimelineItem[] {
    const items = this.items(section, 'items');
    let milestones = this.timelineItems.get(items);
    if (!milestones) {
      milestones = items.map((item) => ({ label: item['label'], title: item['title'] ?? '', body: item['body'], imageUrl: item['imageUrl'] }));
      this.timelineItems.set(items, milestones);
    }
    return milestones;
  }

  headerLinks(section: StoreSection): SaSiteHeaderLink[] {
    return this.items(section, 'links')
      .filter((item) => item['label']?.trim())
      .map((item) => ({ label: item['label'] ?? '', href: item['href'] || '#' }));
  }

  headerActions(section: StoreSection): SaSiteHeaderAction[] {
    const { theme, mode } = this.look();
    const actions: readonly SaSiteHeaderAction[] = HEADER_ACTIONS.filter((action) => section.settings[action.setting] === true);
    if (!theme.visitorSwitch) return [...actions];
    return [{ id: MODE_ACTION, icon: mode === 'dark' ? 'Sun' : 'Moon', label: mode === 'dark' ? 'Ver en claro' : 'Ver en oscuro' }, ...actions];
  }

  onHeaderAction(action: SaSiteHeaderAction): void {
    if (action.id === MODE_ACTION) this.modeChange.emit(this.look().mode === 'dark' ? 'light' : 'dark');
  }

  /** El velo sobre la imagen de un banner, de 0 a 0.8. */
  overlay(section: StoreSection): number {
    return (Number(section.settings['overlay']) || 0) / 100;
  }

  collections(section: StoreSection): { name: string; image: string }[] {
    const names = section.settings['source'] === 'categories' ? SAMPLE_CATEGORIES : SAMPLE_COLLECTIONS;
    const limit = Number(section.settings['limit']) || 0;
    return Array.from({ length: limit }, (_, index) => ({ name: names[index % names.length] ?? '', image: sampleImage(60 + index * 50, '') }));
  }

  intervalMs(section: StoreSection): number {
    return (Number(section.settings['interval']) || 5) * 1000;
  }

  products(section: StoreSection): SampleProduct[] {
    const limit = Number(section.settings['limit']) || 0;
    return Array.from({ length: limit }, (_, index) => ({
      name: SAMPLE_NAMES[index % SAMPLE_NAMES.length] ?? 'Producto',
      price: `$${(19 + index * 7).toFixed(2)}`,
      image: sampleImage(30 + index * 40, ''),
    }));
  }

  columns(section: StoreSection): number {
    return this.mobile() ? 2 : Number(section.settings['columns']) || 3;
  }
}
