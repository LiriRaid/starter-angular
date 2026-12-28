import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideSampleData } from '../../../../data.providers';
import { signal } from '@angular/core';
import { provideRouter, Router } from '@angular/router';
import { NAV_APP_NAME_TOKEN } from '@core/navigation/navigation.tokens';
import { Sidebar } from './sidebar';
import { LayoutService } from '../../services/layout.service';
import { provideAppSearch } from '../../providers/app-search.providers';
import { SidebarStatus } from '../enums/sidebar-status.enum';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';

class LayoutServiceMock {
  readonly state = signal(SidebarStatus.EXPANDED);
  readonly isMobile = signal(false);
  readonly isOpen = signal(true);
  readonly getNavigationGroups = vi.fn(() => []);
  readonly setOpen = vi.fn((open: boolean) => this.isOpen.set(open));
  readonly updateCurrentUrl = vi.fn();
  readonly handleNavigationChange = vi.fn();
  readonly expandParentsOfActiveItem = vi.fn();
  readonly expandParentsIfNoManualExpansion = vi.fn();
  readonly collapseAll = vi.fn();
  readonly onTransitionClosed = vi.fn();
  readonly setMobile = vi.fn((isMobile: boolean) => this.isMobile.set(isMobile));
}

describe('Sidebar', () => {
  // Las cifras del menú salen de los avisos: los datos de ejemplo los dan.
  beforeEach(() => TestBed.configureTestingModule({ providers: [provideSampleData()] }));
  let fixture: ComponentFixture<Sidebar>;
  let component: Sidebar;
  let layoutService: LayoutServiceMock;
  let router: Router;

  beforeEach(async () => {
    TestBed.overrideComponent(Sidebar, {
      set: {
        imports: [],
        template: '',
      },
    });

    await TestBed.configureTestingModule({
      imports: [Sidebar],
      providers: [
        provideRouter([]),
        { provide: LayoutService, useClass: LayoutServiceMock },
        { provide: NAV_APP_NAME_TOKEN, useValue: 'inventory' },
        provideAppSearch(),
      ],
    }).compileComponents();

    fixture = TestBed.createComponent(Sidebar);
    component = fixture.componentInstance;
    layoutService = TestBed.inject(LayoutService) as unknown as LayoutServiceMock;
    router = TestBed.inject(Router);
  });

  it('muestra el nombre del proyecto como marca, con su inicial', () => {
    expect(component.brandTitle).toBe('inventory');
    expect(component.brandInitial).toBe('I');
  });

  it('isHidden oculta solo los items que lo piden con `hidden`', () => {
    expect(component.isHidden({ id: 'secret', title: 'Secret', hidden: () => true })).toBe(true);
    expect(component.isHidden({ id: 'metrics', title: 'Metrics', hidden: () => false })).toBe(false);
    expect(component.isHidden({ id: 'plain', title: 'Plain' })).toBe(false);
  });

  it('isActive marca el item cuyo link es la URL actual', () => {
    expect(component.isActive({ id: 'root', title: 'Root', link: '/' })).toBe(true);
    expect(component.isActive({ id: 'users', title: 'Users', link: '/users' })).toBe(false);
  });

  it('muestra la barra lateral en escritorio solo cuando la disposición está expandida', () => {
    expect(component.isSidebarVisible()).toBe(true);

    layoutService.state.set(SidebarStatus.COLLAPSED);

    expect(component.isSidebarVisible()).toBe(false);
  });

  it('navega a los enlaces y mantiene la barra abierta en escritorio expandido', () => {
    const navigateSpy = vi.spyOn(router, 'navigate').mockResolvedValue(true);

    component.navigate('/dashboard');

    expect(navigateSpy).toHaveBeenCalledWith(['/dashboard']);
    expect(layoutService.setOpen).not.toHaveBeenCalledWith(false);
  });

  it('cierra la barra lateral tras navegar en móvil', () => {
    const navigateSpy = vi.spyOn(router, 'navigate').mockResolvedValue(true);
    layoutService.isMobile.set(true);

    component.navigate('/dashboard');

    expect(navigateSpy).toHaveBeenCalledWith(['/dashboard']);
    expect(layoutService.setOpen).toHaveBeenCalledWith(false);
  });

  it('un item con hijos y sin link abre y cierra sus hijos', () => {
    const folder = {
      id: 'reports',
      title: 'Settings',
      children: [{ id: 'summary', title: 'Resumen', link: '/reports/summary' }],
      unfolded: false,
    };

    component.unfolItem(folder);
    expect(folder.unfolded).toBe(true);

    component.unfolItem(folder);
    expect(folder.unfolded).toBe(false);
  });

  it('limpia el estado temporal de restaurar la búsqueda contraída cuando el escritorio se cierra desde fuera', () => {
    layoutService.state.set(SidebarStatus.COLLAPSED);

    component.onCollapsedSearchClick();
    fixture.detectChanges();

    expect(component['restoreCollapsedAfterSearch']()).toBe(true);

    layoutService.setOpen(false);
    fixture.detectChanges();

    expect(component['restoreCollapsedAfterSearch']()).toBe(false);
    expect(component['collapseFoldersAfterCollapsedSearchNav']()).toBe(false);
  });

  describe('search', () => {
    const TREE = [
      {
        label: 'General',
        items: [
          { id: 'users', title: 'Usuarios', link: '/users' },
          { id: 'reports', title: 'Reportes', link: '/reports' },
        ],
      },
    ];

    it('deja el árbol entero al buscar: los resultados están en el popover del buscador', () => {
      layoutService.getNavigationGroups.mockReturnValue(TREE as never);
      component.searchInput.setValue('usu');
      expect(component.navigationGroups()).toBe(TREE);
    });

    it('lista por defecto las páginas de la navegación', async () => {
      layoutService.getNavigationGroups.mockReturnValue(TREE as never);
      const results = await component.searchSource('rep');
      expect(results).toEqual([
        expect.objectContaining({ id: 'reports', title: 'Reportes', link: '/reports' }),
      ]);
    });

    it('va al resultado elegido', () => {
      const navigate = vi.spyOn(router, 'navigate').mockResolvedValue(true);
      component.onSearchResult({ id: 'users', title: 'Usuarios', link: '/users' });
      expect(navigate).toHaveBeenCalledWith(['/users']);
    });

    it('vuelve a contraerse tras elegir, cuando se abrió desde la barra contraída', () => {
      vi.spyOn(router, 'navigate').mockResolvedValue(true);
      layoutService.state.set(SidebarStatus.COLLAPSED);
      layoutService.isOpen.set(false);
      component.onCollapsedSearchClick();
      component.onSearchResult({ id: 'users', title: 'Usuarios', link: '/users' });
      expect(layoutService.setOpen).toHaveBeenLastCalledWith(false);
    });
  });

  describe('layout', () => {
    const preferences = (): DesignPreferencesService => TestBed.inject(DesignPreferencesService);

    it('no es compacta en la disposición por defecto', () => {
      expect(component.compact()).toBe(false);
    });

    it('es compacta en una disposición compacta y vuelve con la siguiente', () => {
      preferences().set('layout', 'compact-joined');
      expect(component.compact()).toBe(true);
      preferences().set('layout', 'floating-wide');
      expect(component.compact()).toBe(false);
    });

    it('es el cajón de todas las disposiciones en una pantalla pequeña, compacta o no', () => {
      preferences().set('layout', 'compact-joined');
      layoutService.isMobile.set(true);
      expect(component.compact()).toBe(false);
    });
  });
});
