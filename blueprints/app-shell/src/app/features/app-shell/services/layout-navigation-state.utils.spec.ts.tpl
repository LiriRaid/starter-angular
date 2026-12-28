import { describe, expect, it } from 'vitest';
import {
  collapseAllItems,
  collapseItemsNotContainingRoute,
  expandParentsOfActiveItem,
  hasAnyManualExpansion,
  restoreExpansionState,
  saveExpansionState,
} from './layout-navigation-state.utils';
import type { NavigationGroup } from '@core/navigation/navigation.types';

function makeGroups(): readonly NavigationGroup[] {
  return [
    {
      label: 'Group A',
      items: [
        {
          id: 'parent',
          title: 'Parent',
          unfolded: true,
          children: [{ id: 'child', title: 'Child', link: '/reports/summary' }],
        },
        { id: 'leaf', title: 'Leaf', link: '/dashboard/overview' },
      ],
    },
  ];
}

describe('saveExpansionState', () => {
  it('captura en un Map el estado desplegado de cada elemento', () => {
    const groups = makeGroups();
    const state = saveExpansionState(groups);

    expect(state.size).toBeGreaterThan(0);
    const parentEntry = [...state.entries()].find(([, v]) => v === true);
    expect(parentEntry).toBeDefined();
  });

  it('registra false en los elementos que no están desplegados', () => {
    const groups = makeGroups();
    groups[0].items[0].unfolded = false;
    const state = saveExpansionState(groups);

    const falseEntries = [...state.values()].filter((v) => v === false);
    expect(falseEntries.length).toBeGreaterThan(0);
  });
});

describe('restoreExpansionState', () => {
  it('restaura el estado desplegado desde el Map guardado', () => {
    const groups = makeGroups();
    const state = saveExpansionState(groups);

    groups[0].items[0].unfolded = false;
    restoreExpansionState(groups, state);

    expect(groups[0].items[0].unfolded).toBe(true);
  });
});

describe('expandParentsOfActiveItem', () => {
  it('expande los padres cuyos hijos contienen la ruta activa', () => {
    const groups = makeGroups();
    groups[0].items[0].unfolded = false;
    const initial = saveExpansionState(groups);

    expandParentsOfActiveItem(groups, '/reports/summary', initial);

    expect(groups[0].items[0].unfolded).toBe(true);
  });

  it('no expande elementos ajenos a la ruta actual', () => {
    const groups = makeGroups();
    groups[0].items[0].unfolded = false;
    const initial = saveExpansionState(groups);

    expandParentsOfActiveItem(groups, '/dashboard/overview', initial);

    expect(groups[0].items[0].unfolded).toBe(false);
  });
});

describe('hasAnyManualExpansion', () => {
  it('devuelve false cuando no hay nada desplegado más allá de lo que pide la ruta', () => {
    const groups = makeGroups();
    groups[0].items[0].unfolded = false;
    const initial = saveExpansionState(groups);

    expect(hasAnyManualExpansion(groups, '/reports/summary', initial)).toBe(false);
  });

  it('devuelve true cuando hay desplegado un elemento que no es de la ruta actual', () => {
    const groups = makeGroups();
    const initial = new Map<string, boolean>();

    expect(hasAnyManualExpansion(groups, '/dashboard/overview', initial)).toBe(true);
  });
});

describe('collapseItemsNotContainingRoute', () => {
  it('contrae los elementos cuyo subárbol no contiene la ruta actual', () => {
    const groups = makeGroups();
    groups[0].items[0].unfolded = true;

    collapseItemsNotContainingRoute(groups, '/dashboard/overview');

    expect(groups[0].items[0].unfolded).toBe(false);
  });

  it('deja expandidos los elementos que contienen la ruta actual', () => {
    const groups = makeGroups();
    groups[0].items[0].unfolded = true;

    collapseItemsNotContainingRoute(groups, '/reports/summary');

    expect(groups[0].items[0].unfolded).toBe(true);
  });
});

describe('collapseAllItems', () => {
  it('pone unfolded = false en todos los elementos', () => {
    const groups = makeGroups();

    collapseAllItems(groups);

    const allCollapsed = groups.every((g) =>
      g.items.every((item) => {
        const childrenCollapsed = (item.children ?? []).every((c) => !c.unfolded);
        return !item.unfolded && childrenCollapsed;
      }),
    );
    expect(allCollapsed).toBe(true);
  });
});
