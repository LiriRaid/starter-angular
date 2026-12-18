import { ChangeDetectionStrategy, Component, computed, input, output } from '@angular/core';

import type { StoreSection } from '@core/store-design/store-design';
import { FACTORY_STORE_LOOK, type StoreLook, type StoreMode } from '@core/store-design/store-theme';
import { SaSiteHeader, type SaSiteHeaderAction, type SaSiteHeaderLink } from '@shared/components';
import { settingItems, settingText } from './section-content';

/** Los botones del header, cada uno con el ajuste que lo muestra; el carrito lleva un número de muestra. */
const HEADER_ACTIONS: readonly (SaSiteHeaderAction & { readonly setting: string })[] = [
  { setting: 'showSearch', id: 'search', icon: 'Search', label: 'Buscar' },
  { setting: 'showAccount', id: 'account', icon: 'User', label: 'Tu cuenta' },
  { setting: 'showCart', id: 'cart', icon: 'ShoppingCart', label: 'Carrito', count: 2 },
];

const MODE_ACTION = 'mode';

/** El header de la tienda: marca, enlaces y botones; con el cambio de modo si la tienda lo deja al visitante. */
@Component({
  selector: '__PREFIX__-store-header-section',
  imports: [SaSiteHeader],
  template: `
    <sa-site-header
      class="store-header"
      [brand]="text('brand')"
      [logoUrl]="text('logoUrl') || undefined"
      [links]="links()"
      [actions]="actions()"
      [mode]="text('mode') === 'fixed' ? 'fixed' : 'pill'"
      ariaLabel="Navegación de la tienda"
      (actionClick)="onAction($event)"
    />
  `,
  styles: `
    .store-header {
      --sa-site-header-bg: var(--store-bg);
      --sa-site-header-text: var(--store-text);
      --sa-site-header-muted: var(--store-muted);
      --sa-site-header-border: var(--store-border);
      --sa-site-header-accent: var(--store-primary);
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreHeaderSection {
  readonly section = input.required<StoreSection>();
  /** El modo que se ve decide el icono del botón que lo cambia. */
  readonly look = input<StoreLook>(FACTORY_STORE_LOOK);

  /** Se pulsó el botón que cambia entre claro y oscuro: trae el modo al que se pasa. */
  readonly modeChange = output<StoreMode>();

  protected readonly links = computed<SaSiteHeaderLink[]>(() =>
    settingItems(this.section(), 'links')
      .filter((item) => item['label']?.trim())
      .map((item) => ({ label: item['label'] ?? '', href: item['href'] || '#' })),
  );

  protected readonly actions = computed<SaSiteHeaderAction[]>(() => {
    const { theme, mode } = this.look();
    const settings = this.section().settings;
    const actions: SaSiteHeaderAction[] = HEADER_ACTIONS.filter((action) => settings[action.setting] === true);
    if (!theme.visitorSwitch) return actions;
    return [{ id: MODE_ACTION, icon: mode === 'dark' ? 'Sun' : 'Moon', label: mode === 'dark' ? 'Ver en claro' : 'Ver en oscuro' }, ...actions];
  });

  protected text(key: string): string {
    return settingText(this.section(), key);
  }

  protected onAction(action: SaSiteHeaderAction): void {
    if (action.id === MODE_ACTION) this.modeChange.emit(this.look().mode === 'dark' ? 'light' : 'dark');
  }
}
