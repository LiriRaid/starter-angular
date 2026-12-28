import { ChangeDetectionStrategy, Component, computed, inject } from '@angular/core';
import { RouterLink } from '@angular/router';

import { NAV_APP_NAME_TOKEN, NAV_TREE_TOKEN } from '@core/navigation/navigation.tokens';
import type { NavigationItem } from '@core/navigation/navigation.types';
import { SessionService } from '@core/session/session.service';
import { SaButton, SaIcon } from '@shared/components';
import { BUILD_STEPS, STARTER_ANGULAR_URL, STARTER_LINKS } from './home.data';

/** Un módulo del panel como lo muestra el Inicio: su grupo del menú, su icono y para qué sirve. */
interface ModuleCard {
  readonly group: string;
  readonly item: NavigationItem;
}

/**
 * La primera pantalla del panel: la bienvenida al proyecto, sus módulos (los del menú, en su orden), lo que falta
 * conectar y los enlaces de Starter Angular. Cámbiala por tu propio inicio cuando quieras.
 */
@Component({
  selector: '__PREFIX__-home',
  imports: [RouterLink, SaButton, SaIcon],
  templateUrl: './home.html',
  styleUrl: './home.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { class: 'block' },
})
export class Home {
  protected readonly appName = inject(NAV_APP_NAME_TOKEN);
  private readonly tree = inject(NAV_TREE_TOKEN);
  private readonly session = inject(SessionService);
  protected readonly steps = BUILD_STEPS;
  protected readonly links = STARTER_LINKS;
  protected readonly repository = STARTER_ANGULAR_URL;
  protected readonly firstName = computed(() => this.session.user()?.name.split(' ')[0] ?? '');

  /** Los módulos visibles del menú, también los de una carpeta, menos el Inicio mismo. */
  protected readonly modules = computed<readonly ModuleCard[]>(() =>
    this.tree.flatMap((group) =>
      group.items
        .flatMap((item) => (item.children?.length ? item.children.map((child) => ({ ...child, icon: child.icon ?? item.icon })) : [item]))
        .filter((item) => item.link && item.id !== 'home' && !item.hidden?.(item))
        .map((item) => ({ group: group.label ?? '', item })),
    ),
  );
}
