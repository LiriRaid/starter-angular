import { TestBed } from '@angular/core/testing';
import { By } from '@angular/platform-browser';
import { SaTable } from '@shared/components';
import { UsersService } from './users.service';
import { Permissions } from './permissions';

describe('pantalla de permisos', () => {
  const api = { permissions: vi.fn().mockResolvedValue([{ code: 'storefront.write', name: 'Publicar la tienda' }]) };
  beforeEach(() => TestBed.configureTestingModule({ imports: [Permissions], providers: [
    { provide: UsersService, useValue: api },
  ] }));

  it('muestra el catálogo de permisos en la tabla compartida', async () => {
    const fixture = TestBed.createComponent(Permissions);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(api.permissions).toHaveBeenCalled();
    expect(element.textContent).toContain('Publicar la tienda');
    expect(element.querySelector('sa-tabs')).toBeNull();
    expect(fixture.debugElement.query(By.directive(SaTable))).not.toBeNull();
    expect(element.querySelector('.permission-icon-box')?.getAttribute('style')).toContain('--permission-color: var(--color-blue-500)');
    expect(element.querySelector('.permission-code-chip')?.textContent?.trim()).toBe('Tienda');
    expect(element.querySelector('.permission-code-chip')?.getAttribute('style')).toContain('--permission-color: var(--color-blue-500)');
  });

  it('usa los colores de cada módulo e iconos distintos para los permisos', () => {
    const fixture = TestBed.createComponent(Permissions);
    const component = fixture.componentInstance;
    expect(component.icon('users.manage')).toBe('UserPlus');
    expect(component.icon('roles.manage')).toBe('Settings');
    expect(component.icon('permissions.read')).toBe('Lock');
    expect(component.color('users.manage')).toContain('red');
    expect(component.color('roles.manage')).toContain('pink');
    expect(component.color('permissions.read')).toContain('amber');
  });

  const cards = (element: HTMLElement) => Array.from(element.querySelectorAll('.admin-kpi-card')).map((card) => Array.from(card.querySelectorAll('span.truncate')).map((part) => part.textContent!.trim()).join(' | '));

  it('cuenta el catálogo por módulo y por tipo, y lo filtra', async () => {
    api.permissions.mockResolvedValueOnce([{ code: 'backoffice.access', name: 'Entrar' }, { code: 'users.read', name: 'Consultar usuarios' }, { code: 'users.manage', name: 'Administrar usuarios' }]);
    const fixture = TestBed.createComponent(Permissions);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(cards(element)).toEqual(['Permisos | 3 | En el catálogo', 'Módulos | 2 | Backoffice, Usuarios', 'De consulta | 1 | Solo leen', 'De cambios | 1 | Crean, editan o borran']);
    fixture.componentInstance.moduleFilter.set('Usuarios');
    fixture.componentInstance.search.set('consultar');
    await fixture.whenStable();
    expect(element.querySelectorAll('tbody tr')).toHaveLength(1);
    expect(element.textContent).toContain('users.read');
  });
});
