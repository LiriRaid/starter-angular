import { InjectionToken } from '@angular/core';
import type { NavigationGroup } from './navigation.types';

/** El árbol de navegación. Lo provee `provideNavigation`, así `core` nunca importa el árbol. */
export const NAV_TREE_TOKEN = new InjectionToken<readonly NavigationGroup[]>('NAV_TREE_TOKEN');

/** Nombre que se añade a los títulos de página. */
export const NAV_APP_NAME_TOKEN = new InjectionToken<string>('NAV_APP_NAME_TOKEN');
