import { ComponentFixture, TestBed } from '@angular/core/testing';
import { NO_ERRORS_SCHEMA, signal } from '@angular/core';
import { provideRouter, Router } from '@angular/router';
import { Header } from './header';
import { LayoutService } from '../../services/layout.service';
import { BreadcrumbService } from '@core/navigation/breadcrumb.service';
import { ThemeService } from '@core/theme/theme.service';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';

class LayoutServiceMock {
  readonly state = signal('EXPANDED');
  readonly isOpen = vi.fn(() => true);
  readonly isMobile = vi.fn(() => false);
  readonly toggle = vi.fn();
  readonly collapseAll = vi.fn();
  readonly expandParentsOfActiveItem = vi.fn();
  readonly expandParentsIfNoManualExpansion = vi.fn();
}

class ThemeServiceMock {
  readonly mode = signal<'light' | 'dark'>('dark');
  readonly primaryColorKey = signal('black');
  readonly surfaceColorKey = signal('neutral');
  readonly toggleMode = vi.fn(() => {
    this.mode.update((mode) => (mode === 'dark' ? 'light' : 'dark'));
  });
  readonly applyColor = vi.fn();
  readonly applySurface = vi.fn();
}

describe('Header', () => {
  let fixture: ComponentFixture<Header>;
  let component: Header;
  let layoutService: LayoutServiceMock;
  let themeService: ThemeServiceMock;
  let router: Router;

  beforeEach(async () => {
    TestBed.overrideComponent(Header, {
      set: {
        imports: [],
        template: '',
      },
    });

    await TestBed.configureTestingModule({
      imports: [Header],
      providers: [
        provideRouter([]),
        { provide: LayoutService, useClass: LayoutServiceMock },
        { provide: ThemeService, useClass: ThemeServiceMock },
        {
          provide: BreadcrumbService,
          useValue: {
            breadcrumbs: signal([]),
          },
        },
      ],
    }).compileComponents();

    fixture = TestBed.createComponent(Header);
    component = fixture.componentInstance;
    layoutService = TestBed.inject(LayoutService) as unknown as LayoutServiceMock;
    themeService = TestBed.inject(ThemeService) as unknown as ThemeServiceMock;
    router = TestBed.inject(Router);
    fixture.detectChanges();
  });

  it('contrae las carpetas antes de alternar la barra lateral de escritorio', () => {
    component.toggleSidebar();

    expect(layoutService.collapseAll).toHaveBeenCalled();
    expect(layoutService.toggle).toHaveBeenCalledWith(router.url);
  });

  it('expande los padres al abrir la barra lateral de escritorio', () => {
    layoutService.isOpen.mockReturnValue(false);

    component.toggleSidebar();

    expect(layoutService.expandParentsOfActiveItem).toHaveBeenCalledWith(router.url);
  });

  it('solo alterna la barra lateral móvil, sin contraer las carpetas', () => {
    layoutService.isMobile.mockReturnValue(true);

    component.toggleSidebar();

    expect(layoutService.toggle).toHaveBeenCalledWith(router.url);
    expect(layoutService.collapseAll).not.toHaveBeenCalled();
  });

  it('cambia el modo del tema con ThemeService', () => {
    component.toggleTheme();

    expect(themeService.toggleMode).toHaveBeenCalled();
    expect(component.isDark()).toBe(false);
  });
});

describe('preferencia de migas de la cabecera', () => {
  const render = async () => {
    // La plantilla real, con sus hijos como elementos simples: aquí solo importa el hueco de las migas.
    TestBed.overrideComponent(Header, { set: { imports: [], schemas: [NO_ERRORS_SCHEMA] } });
    await TestBed.configureTestingModule({
      imports: [Header],
      providers: [
        provideRouter([]),
        { provide: LayoutService, useClass: LayoutServiceMock },
        { provide: ThemeService, useClass: ThemeServiceMock },
        { provide: BreadcrumbService, useValue: { breadcrumbs: signal([]) } },
      ],
    }).compileComponents();
    const fixture = TestBed.createComponent(Header);
    fixture.detectChanges();
    return fixture;
  };

  it('muestra las migas y las oculta cuando se apaga "Mostrar breadcrumb"', async () => {
    const fixture = await render();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('app-breadcrumb')).not.toBeNull();

    TestBed.inject(DesignPreferencesService).set('showBreadcrumb', false);
    fixture.detectChanges();
    expect(element.querySelector('app-breadcrumb')).toBeNull();
  });

  it('muestra un buscador en lugar de las migas en una disposición compacta, diga lo que diga "Mostrar breadcrumb"', async () => {
    const fixture = await render();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('app-header-search')).toBeNull();

    TestBed.inject(DesignPreferencesService).set('layout', 'compact-joined');
    fixture.detectChanges();
    expect(element.querySelector('app-header-search')).not.toBeNull();
    expect(element.querySelector('app-breadcrumb')).toBeNull();

    TestBed.inject(DesignPreferencesService).set('layout', 'floating-wide');
    fixture.detectChanges();
    expect(element.querySelector('app-header-search')).toBeNull();
    expect(element.querySelector('app-breadcrumb')).not.toBeNull();
  });

  it('mueve el menú del usuario de la barra lateral a la cabecera en una disposición compacta', async () => {
    const fixture = await render();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('app-user-menu')).toBeNull();

    TestBed.inject(DesignPreferencesService).set('layout', 'compact-joined');
    fixture.detectChanges();
    expect(element.querySelector('app-user-menu')).not.toBeNull();

    TestBed.inject(DesignPreferencesService).set('layout', 'floating-wide');
    fixture.detectChanges();
    expect(element.querySelector('app-user-menu')).toBeNull();
  });

  it('vuelve a las migas en una pantalla pequeña, donde todas las disposiciones usan el mismo cajón', async () => {
    const fixture = await render();
    const element = fixture.nativeElement as HTMLElement;
    TestBed.inject(DesignPreferencesService).set('layout', 'compact-joined');
    (TestBed.inject(LayoutService) as unknown as LayoutServiceMock).isMobile.mockReturnValue(true);
    fixture.detectChanges();
    expect(element.querySelector('app-header-search')).toBeNull();
    expect(element.querySelector('app-breadcrumb')).not.toBeNull();
  });
});
