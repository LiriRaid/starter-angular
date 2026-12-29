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
  /** Cuántas tarjetas lleva su fila en cada ancho (`--row-<ancho>`): lo lee `home.css`. */
  readonly rows: Readonly<Record<string, number>>;
}

/** Cuántas tarjetas caben por fila en cada ancho; dónde empieza cada uno está en los `@container` de `home.css`. */
const PER_ROW = { '--row-sm': 2, '--row-md': 3, '--row-lg': 4, '--row-xl': 5, '--row-2xl': 7 } as const;

/** Las tarjetas de la fila de `index` si caben `max`: las filas quedan parejas y las de más van abajo (13 en dos filas, 6 y 7). */
export function cardsInRow(index: number, total: number, max: number): number {
  const rows = Math.ceil(total / max);
  const short = Math.floor(total / rows);
  const shortRows = rows - (total % rows);
  return index < short * shortRows ? short : short + 1;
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
  protected readonly modules = computed<readonly ModuleCard[]>(() => {
    const modules = this.tree.flatMap((group) =>
      group.items
        .flatMap((item) => (item.children?.length ? item.children.map((child) => ({ ...child, icon: child.icon ?? item.icon })) : [item]))
        .filter((item) => item.link && item.id !== 'home' && !item.hidden?.(item))
        .map((item) => ({ group: group.label ?? '', item })),
    );
    return modules.map((module, index) => ({
      ...module,
      rows: Object.fromEntries(Object.entries(PER_ROW).map(([width, max]) => [width, cardsInRow(index, modules.length, max)])),
    }));
  });
}
