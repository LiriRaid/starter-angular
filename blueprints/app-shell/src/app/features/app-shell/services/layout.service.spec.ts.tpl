import { TestBed } from '@angular/core/testing';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { LayoutService, NAVIGATION_GROUPS_TOKEN, SIDEBAR_INITIAL_STATE } from './layout.service';
import { SidebarStatus } from '../layout/enums/sidebar-status.enum';
import type { NavigationGroup } from '@core/navigation/navigation.types';

function makeGroups(): readonly NavigationGroup[] {
  return [
    {
      label: 'Group',
      items: [
        {
          id: 'parent',
          title: 'Parent',
          unfolded: false,
          children: [{ id: 'child', title: 'Child', link: '/reports/summary' }],
        },
        { id: 'leaf', title: 'Leaf', link: '/dashboard' },
      ],
    },
  ];
}

function setup(initialState = SidebarStatus.EXPANDED, innerWidth = 1280) {
  Object.defineProperty(window, 'innerWidth', {
    value: innerWidth,
    configurable: true,
    writable: true,
  });

  TestBed.configureTestingModule({
    providers: [
      LayoutService,
      { provide: NAVIGATION_GROUPS_TOKEN, useValue: makeGroups() },
      { provide: SIDEBAR_INITIAL_STATE, useValue: initialState },
    ],
  });

  return TestBed.inject(LayoutService);
}

describe('LayoutService', () => {
  beforeEach(() => {
    vi.useFakeTimers();
    TestBed.resetTestingModule();
  });

  afterEach(() => {
    vi.useRealTimers();
  });

  // =========================
  // Initialization
  // =========================

  describe('initialization', () => {
    it('arranca como escritorio expandido cuando innerWidth >= 1024 e initialState es EXPANDED', () => {
      const service = setup(SidebarStatus.EXPANDED, 1280);

      expect(service.isMobile()).toBe(false);
      expect(service.isOpen()).toBe(true);
      expect(service.shouldRender()).toBe(true);
      expect(service.state()).toBe(SidebarStatus.EXPANDED);
    });

    it('arranca como escritorio contraído cuando initialState es COLLAPSED', () => {
      const service = setup(SidebarStatus.COLLAPSED, 1280);

      expect(service.isMobile()).toBe(false);
      expect(service.isOpen()).toBe(false);
      expect(service.shouldRender()).toBe(true);
      expect(service.state()).toBe(SidebarStatus.COLLAPSED);
    });

    it('arranca como móvil cuando innerWidth < 1024', () => {
      const service = setup(SidebarStatus.EXPANDED, 768);

      expect(service.isMobile()).toBe(true);
      expect(service.isOpen()).toBe(false);
      expect(service.shouldRender()).toBe(false);
    });
  });

  // =========================
  // estado calculado
  // =========================

  describe('state', () => {
    it('devuelve EXPANDED cuando isOpen es true', () => {
      const service = setup();
      service.setOpen(true);
      expect(service.state()).toBe(SidebarStatus.EXPANDED);
    });

    it('devuelve COLLAPSED cuando isOpen es false', () => {
      const service = setup();
      service.setOpen(false);
      expect(service.state()).toBe(SidebarStatus.COLLAPSED);
    });
  });

  // =========================
  // setOpen — escritorio
  // =========================

  describe('setOpen (escritorio)', () => {
    it('abre y cierra directamente en escritorio', () => {
      const service = setup(SidebarStatus.COLLAPSED);

      service.setOpen(true);
      expect(service.isOpen()).toBe(true);

      service.setOpen(false);
      expect(service.isOpen()).toBe(false);
    });

    it('actualiza lastUrl cuando se entrega currentUrl', () => {
      const service = setup();
      service.setOpen(true, '/reports/summary');
      expect(service['_lastUrl']).toBe('/reports/summary');
    });
  });

  // =========================
  // setOpen — móvil
  // =========================

  describe('setOpen (móvil)', () => {
    it('cierra de inmediato en móvil, sin rAF', () => {
      const service = setup(SidebarStatus.EXPANDED, 768);

      service.setOpen(false);

      expect(service.isOpen()).toBe(false);
    });

    it('activa shouldRender y abre con doble rAF en móvil', () => {
      const service = setup(SidebarStatus.EXPANDED, 768);

      service.setOpen(true);

      expect(service.shouldRender()).toBe(true);
      expect(service.isOpen()).toBe(false);

      vi.runAllTimers();

      expect(service.isOpen()).toBe(true);
    });
  });

  // =========================
  // toggle
  // =========================

  describe('toggle', () => {
    it('alterna de abierto a cerrado', () => {
      const service = setup(SidebarStatus.EXPANDED);
      expect(service.isOpen()).toBe(true);

      service.toggle();

      expect(service.isOpen()).toBe(false);
    });

    it('alterna de cerrado a abierto', () => {
      const service = setup(SidebarStatus.COLLAPSED);
      expect(service.isOpen()).toBe(false);

      service.toggle();

      expect(service.isOpen()).toBe(true);
    });
  });

  // =========================
  // onTransitionClosed
  // =========================

  describe('onTransitionClosed', () => {
    it('oculta la barra lateral cuando termina la transición CSS en móvil', () => {
      const service = setup(SidebarStatus.EXPANDED, 768);

      service.setOpen(false);
      service.onTransitionClosed();

      expect(service.shouldRender()).toBe(false);
    });

    it('no afecta a shouldRender en escritorio', () => {
      const service = setup(SidebarStatus.EXPANDED);

      service.setOpen(false);
      service.onTransitionClosed();

      expect(service.shouldRender()).toBe(true);
    });
  });

  // =========================
  // setMobile — escritorio→móvil
  // =========================

  describe('setMobile (escritorio → móvil)', () => {
    it('entra en transición y se contrae sin pasar todavía a móvil', () => {
      const service = setup(SidebarStatus.EXPANDED, 1280);

      service.setMobile(true);

      expect(service['_isDesktopToMobileTransition']()).toBe(true);
      expect(service.isMobile()).toBe(false);
      expect(service.isOpen()).toBe(false);
    });

    it('completa la transición tras la espera de CSS', () => {
      const service = setup(SidebarStatus.EXPANDED, 1280);

      service.setMobile(true);
      vi.advanceTimersByTime(400);

      expect(service.isMobile()).toBe(true);
      expect(service['_isDesktopToMobileTransition']()).toBe(false);
      expect(service.shouldRender()).toBe(false);
    });

    it('ignora llamadas repetidas a setMobile(true) mientras ya está en transición', () => {
      const service = setup(SidebarStatus.EXPANDED, 1280);

      service.setMobile(true);
      const firstState = service['_isDesktopToMobileTransition']();

      service.setMobile(true);

      expect(service['_isDesktopToMobileTransition']()).toBe(firstState);
    });

    it('bloquea setOpen(false) durante la transición escritorio→móvil', () => {
      const service = setup(SidebarStatus.EXPANDED, 1280);

      service.setMobile(true);
      const openBefore = service.isOpen();

      service.setOpen(false);

      expect(service.isOpen()).toBe(openBefore);
    });
  });

  // =========================
  // setMobile — móvil→escritorio
  // =========================

  describe('setMobile (móvil → escritorio)', () => {
    it('restaura el escritorio expandido con doble rAF', () => {
      const service = setup(SidebarStatus.EXPANDED, 768);

      service.setMobile(false);
      vi.runAllTimers();

      expect(service.isMobile()).toBe(false);
      expect(service.isOpen()).toBe(true);
      expect(service.shouldRender()).toBe(true);
    });

    it('restaura el escritorio contraído cuando lo estaba antes', () => {
      const service = setup(SidebarStatus.COLLAPSED, 768);

      service.setMobile(false);
      vi.runAllTimers();

      expect(service.isOpen()).toBe(false);
    });
  });

  // =========================
  // setMobile — cancelar la transición
  // =========================

  describe('setMobile (cancelar la transición escritorio→móvil)', () => {
    it('cancela la transición y restaura el escritorio cuando la ventana vuelve a crecer', () => {
      const service = setup(SidebarStatus.EXPANDED, 1280);

      service.setMobile(true);
      service.setMobile(false);

      expect(service['_isDesktopToMobileTransition']()).toBe(false);
      expect(service.isMobile()).toBe(false);
      expect(service.shouldRender()).toBe(true);
    });
  });

  // =========================
  // finishDesktopToMobileTransition
  // =========================

  describe('finishDesktopToMobileTransition', () => {
    it('no hace nada cuando no hay una transición en curso', () => {
      const service = setup(SidebarStatus.EXPANDED);

      service.finishDesktopToMobileTransition();

      expect(service.isMobile()).toBe(false);
    });

    it('finaliza el estado móvil cuando se llama con la transición activa', () => {
      const service = setup(SidebarStatus.EXPANDED, 1280);

      service.setMobile(true);
      service.finishDesktopToMobileTransition();

      expect(service.isMobile()).toBe(true);
      expect(service['_isDesktopToMobileTransition']()).toBe(false);
      expect(service.shouldRender()).toBe(false);
    });
  });

  // =========================
  // updateCurrentUrl
  // =========================

  describe('updateCurrentUrl', () => {
    it('guarda la url internamente', () => {
      const service = setup();

      service.updateCurrentUrl('/reports/alerts');

      expect(service['_lastUrl']).toBe('/reports/alerts');
    });

    it('ignora cadenas vacías', () => {
      const service = setup();
      service.updateCurrentUrl('/reports/alerts');

      service.updateCurrentUrl('');

      expect(service['_lastUrl']).toBe('/reports/alerts');
    });
  });

  // =========================
  // getNavigationGroups / setNavigationGroups
  // =========================

  describe('getNavigationGroups / setNavigationGroups', () => {
    it('devuelve los grupos entregados al inicializar', () => {
      const service = setup();
      const groups = service.getNavigationGroups();

      expect(groups).toHaveLength(1);
      expect(groups[0].label).toBe('Group');
    });

    it('reemplaza los grupos tras setNavigationGroups', () => {
      const service = setup();

      const newGroups: readonly NavigationGroup[] = [{ label: 'New', items: [] }];
      service.setNavigationGroups(newGroups);

      expect(service.getNavigationGroups()[0].label).toBe('New');
    });
  });

  // =========================
  // collapseAll
  // =========================

  describe('collapseAll', () => {
    it('pone unfolded = false en todos los elementos', () => {
      const service = setup();
      service.getNavigationGroups()[0].items[0].unfolded = true;

      service.collapseAll();

      expect(service.getNavigationGroups()[0].items[0].unfolded).toBe(false);
    });
  });

  // =========================
  // expandParentsOfActiveItem
  // =========================

  describe('expandParentsOfActiveItem', () => {
    it('expande los padres que contienen la ruta activa', () => {
      const service = setup();
      expect(service.getNavigationGroups()[0].items[0].unfolded).toBe(false);

      service.expandParentsOfActiveItem('/reports/summary');

      expect(service.getNavigationGroups()[0].items[0].unfolded).toBe(true);
    });
  });

  // =========================
  // expandParentsIfNoManualExpansion
  // =========================

  describe('expandParentsIfNoManualExpansion', () => {
    it('expande los padres cuando no hay expansión manual', () => {
      const service = setup();

      service.expandParentsIfNoManualExpansion('/reports/summary');

      expect(service.getNavigationGroups()[0].items[0].unfolded).toBe(true);
    });

    it('omite la expansión cuando hay elementos desplegados a mano más allá de la ruta activa', () => {
      const service = setup();
      service.getNavigationGroups()[0].items[0].unfolded = true;
      service.updateCurrentUrl('/dashboard');

      service.expandParentsIfNoManualExpansion('/dashboard');

      expect(service.getNavigationGroups()[0].items[0].unfolded).toBe(true);
    });
  });

  // =========================
  // handleNavigationChange
  // =========================

  describe('handleNavigationChange', () => {
    it('actualiza la última url', () => {
      const service = setup();

      service.handleNavigationChange('/reports/alerts');

      expect(service['_lastUrl']).toBe('/reports/alerts');
    });

    it('contrae y vuelve a expandir los elementos en móvil cuando la barra está abierta', () => {
      const service = setup(SidebarStatus.EXPANDED, 768);
      service.getNavigationGroups()[0].items[0].unfolded = true;

      vi.runAllTimers();
      service.setOpen(true);
      vi.runAllTimers();

      service.handleNavigationChange('/reports/summary');

      expect(service.getNavigationGroups()[0].items[0].unfolded).toBe(true);
    });

    it('no toca la expansión en escritorio', () => {
      const service = setup();
      service.getNavigationGroups()[0].items[0].unfolded = true;

      service.handleNavigationChange('/dashboard');

      expect(service.getNavigationGroups()[0].items[0].unfolded).toBe(true);
    });
  });
});
