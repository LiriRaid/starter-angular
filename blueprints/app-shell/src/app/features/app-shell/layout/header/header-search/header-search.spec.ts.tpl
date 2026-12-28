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

  // The search waits a moment after the last key before it asks the source.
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

  it('shows a search field and no list until something is typed', () => {
    expect(host().querySelector('sa-search')).not.toBeNull();
    expect(host().querySelector('[role="listbox"]')).toBeNull();
  });

  it('lists the pages of the navigation that match what is typed', async () => {
    await search('usu');
    expect(options().map((option) => option.textContent?.trim())).toEqual([
      expect.stringContaining('Usuarios'),
    ]);
  });

  it('finds the pages inside a folder and says which folder holds them', async () => {
    await search('notific');
    expect(options()).toHaveLength(1);
    expect(options()[0].textContent).toContain('Notificaciones');
    expect(options()[0].textContent).toContain('Configuración');
  });

  it('never lists the hidden pages', async () => {
    await search('secreto');
    expect(options()).toHaveLength(0);
  });

  it('says so when nothing matches', async () => {
    await search('zzz');
    expect(host().textContent).toContain('Sin resultados');
  });

  it('goes to the page that is chosen and clears the field', async () => {
    await search('metricas');
    options()[0].click();
    await fixture.whenStable();
    expect(router.navigateByUrl).toHaveBeenCalledWith('/metrics');
    expect(component.control.value).toBe('');
    expect(host().querySelector('[role="listbox"]')).toBeNull();
  });

  it('chooses with the keyboard: the arrows move, Enter goes and Escape closes', async () => {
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
