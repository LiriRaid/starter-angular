import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, Router } from '@angular/router';
import { NavigationGroup } from '@core/navigation/navigation.types';
import { provideAppSearch } from '../../../providers/app-search.providers';
import { LayoutService } from '../../../services/layout.service';
import { HeaderSearch } from './header-search';

const TREE: readonly NavigationGroup[] = [
  {
    label: 'General',
    items: [
      { id: 'metrics', title: 'Métricas', link: '/metrics', icon: 'Home' },
      { id: 'users', title: 'Usuarios', link: '/users', icon: 'Users' },
      { id: 'secret', title: 'Secreto', link: '/secret', hidden: () => true },
    ],
  },
  {
    label: 'Sistema',
    items: [
      {
        id: 'reports',
        title: 'Configuración',
        icon: 'Settings',
        children: [
          { id: 'summary', title: 'Resumen', link: '/reports/summary' },
          { id: 'notifications', title: 'Notificaciones', link: '/reports/alerts' },
        ],
      },
    ],
  },
];

class LayoutServiceMock {
  readonly getNavigationGroups = vi.fn(() => TREE);
}

describe('HeaderSearch', () => {
  let fixture: ComponentFixture<HeaderSearch>;
  let component: HeaderSearch;
  let router: Router;

  const host = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const options = (): HTMLElement[] =>
    Array.from(host().querySelectorAll<HTMLElement>('[role="option"]'));

  const field = (): HTMLInputElement => host().querySelector('input') as HTMLInputElement;
  const key = (name: string): void => {
    field().dispatchEvent(
      new KeyboardEvent('keydown', { key: name, bubbles: true, cancelable: true }),
    );
  };

  // El buscador espera un momento tras la última tecla antes de preguntar a la fuente.
  const search = async (text: string): Promise<void> => {
    field().dispatchEvent(new FocusEvent('focusin', { bubbles: true }));
    component.control.setValue(text);
    await new Promise((resolve) => setTimeout(resolve, 200));
    await fixture.whenStable();
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [HeaderSearch],
      providers: [
        provideRouter([]),
        { provide: LayoutService, useClass: LayoutServiceMock },
        provideAppSearch(),
      ],
    }).compileComponents();
    router = TestBed.inject(Router);
    vi.spyOn(router, 'navigateByUrl').mockResolvedValue(true);
    fixture = TestBed.createComponent(HeaderSearch);
    component = fixture.componentInstance;
    await fixture.whenStable();
  });

  it('muestra un campo de búsqueda y ninguna lista hasta que se escribe algo', () => {
    expect(host().querySelector('sa-search')).not.toBeNull();
    expect(host().querySelector('[role="listbox"]')).toBeNull();
  });

  it('lista las páginas de la navegación que coinciden con lo escrito', async () => {
    await search('usu');
    expect(options().map((option) => option.textContent?.trim())).toEqual([
      expect.stringContaining('Usuarios'),
    ]);
  });

  it('encuentra las páginas dentro de una carpeta y dice cuál las contiene', async () => {
    await search('notific');
    expect(options()).toHaveLength(1);
    expect(options()[0].textContent).toContain('Notificaciones');
    expect(options()[0].textContent).toContain('Configuración');
  });

  it('nunca lista las páginas ocultas', async () => {
    await search('secreto');
    expect(options()).toHaveLength(0);
  });

  it('lo dice cuando nada coincide', async () => {
    await search('zzz');
    expect(host().textContent).toContain('Sin resultados');
  });

  it('va a la página elegida y limpia el campo', async () => {
    await search('metricas');
    options()[0].click();
    await fixture.whenStable();
    expect(router.navigateByUrl).toHaveBeenCalledWith('/metrics');
    expect(component.control.value).toBe('');
    expect(host().querySelector('[role="listbox"]')).toBeNull();
  });

  it('elige con el teclado: las flechas mueven, Enter va y Escape cierra', async () => {
    await search('configuracion');
    expect(options().length).toBeGreaterThan(1);
    key('ArrowDown');
    key('Enter');
    expect(router.navigateByUrl).toHaveBeenCalledWith('/reports/alerts');

    await search('metricas');
    key('Escape');
    await fixture.whenStable();
    expect(component.control.value).toBe('');
    expect(host().querySelector('[role="listbox"]')).toBeNull();
  });
});
