import { TestBed } from '@angular/core/testing';
import { By } from '@angular/platform-browser';
import { SessionService } from '@core/session/session.service';
import { SaButton, SaInput, SaSelect } from '@shared/components';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { UsersService } from './users.service';
import { Roles } from './roles';

describe('pantalla de roles', () => {
  const api = {
    roles: vi.fn().mockResolvedValue([{ id: 'administrator', name: 'Administrador', isSystem: true, color: 'violet', icon: 'ShieldCheck', permissions: ['backoffice.access', 'users.read'] }]),
    permissions: vi.fn().mockResolvedValue([
      { code: 'backoffice.access', name: 'Entrar al backoffice' },
      { code: 'users.read', name: 'Consultar usuarios' },
    ]),
    deleteRole: vi.fn(),
    saveRole: vi.fn(),
  };
  const session = { hasPermission: () => true };
  beforeEach(() => {
    vi.clearAllMocks();
    TestBed.configureTestingModule({ imports: [Roles], providers: [
      { provide: UsersService, useValue: api },
      { provide: SessionService, useValue: session },
    ] });
  });

  it('cuenta los permisos de cada rol en una etiqueta con el color del rol', async () => {
    const fixture = TestBed.createComponent(Roles);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    const chip = element.querySelector<HTMLElement>('td[data-field="permissions"] sa-chip')!;
    expect(chip.textContent!.trim()).toBe('2 permisos');
    expect(chip.style.getPropertyValue('--sa-chip-color')).toBe(element.querySelector<HTMLElement>('.role-icon-box')!.style.getPropertyValue('--role-color'));
  });

  it('ofrece vista de tabla y de tarjetas y edita el Administrador protegido en el modal original', async () => {
    const fixture = TestBed.createComponent(Roles);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.textContent).toContain('Administrador');
    expect(element.textContent).toContain('Rol protegido');
    expect(element.querySelector('sa-tabs')).toBeNull();
    const create = fixture.debugElement.queryAll(By.directive(SaButton)).find((button) => button.componentInstance.label() === 'Crear rol');
    expect(create?.componentInstance.size()).toBe('small');
    const buttons = [...element.querySelectorAll<HTMLButtonElement>('sa-button button')];
    const edit = buttons.find((button) => button.getAttribute('aria-label') === 'Editar rol Administrador');
    expect(edit).toBeDefined();
    expect(buttons.some((button) => button.getAttribute('aria-label')?.startsWith('Eliminar'))).toBe(false);
    edit?.click();
    fixture.detectChanges();
    expect(fixture.componentInstance.editorOpen()).toBe(true);
    expect(fixture.componentInstance.roleId).toBe('administrator');
    const roleCode = fixture.debugElement.queryAll(By.directive(SaInput)).find((input) => input.componentInstance.label() === 'Código del rol');
    expect(roleCode?.componentInstance.readonly()).toBe(true);
    expect(fixture.debugElement.queryAll(By.directive(SaSelect)).some((select) => select.componentInstance.label() === 'Color del rol')).toBe(true);
    expect(fixture.debugElement.queryAll(By.directive(SaSelect)).some((select) => select.componentInstance.label() === 'Icono del rol')).toBe(true);
    const modal = document.querySelector('.sa-modal');
    expect(modal?.querySelector('.sa-modal-footer')?.textContent?.replace(/\s+/g, '')).toBe('CancelarGuardarrol');
    const expand = element.querySelector<HTMLButtonElement>('button[aria-label="Mostrar permisos del rol"]');
    expand?.click();
    fixture.detectChanges();
    expect(element.textContent).toContain('Consultar usuarios');
    buttons.find((button) => button.textContent?.includes('Tarjetas'))?.click();
    fixture.detectChanges();
    expect(element.querySelector('.role-permission-chip')?.textContent).toContain('Entrar al backoffice');
    expect(element.querySelector('.role-icon-box sa-icon')).toBeTruthy();
  });

  it('no carga las etiquetas de permisos salvo que tenga permissions.read', async () => {
    TestBed.overrideProvider(SessionService, { useValue: { hasPermission: (code: string) => code === 'roles.read' } });
    const fixture = TestBed.createComponent(Roles);
    await fixture.whenStable();
    expect(api.roles).toHaveBeenCalled();
    expect(api.permissions).not.toHaveBeenCalled();
  });

  const cards = (element: HTMLElement) => Array.from(element.querySelectorAll('.admin-kpi-card')).map((card) => Array.from(card.querySelectorAll('span.truncate')).map((part) => part.textContent!.trim()).join(' | '));

  it('resume los roles sobre la lista y los busca por nombre', async () => {
    const fixture = TestBed.createComponent(Roles);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(cards(element)).toEqual(['Roles | 1 | 1 protegido', 'Personalizados | 0 | Creados por tu equipo', 'Permisos del catálogo | 2 | Se asignan a los roles', 'El más completo | 2 | Administrador']);
    fixture.componentInstance.search.set('nada');
    await fixture.whenStable();
    expect(element.textContent).toContain('Ningún rol coincide');
  });

  it('dibuja los roles anunciados mientras cargan', async () => {
    TestBed.inject(SkeletonHintsStore).set({ roles: { rows: 3 } });
    api.roles.mockReturnValueOnce(new Promise(() => undefined));
    const fixture = TestBed.createComponent(Roles);
    fixture.detectChanges();
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelectorAll('tbody tr[data-sk-row]')).toHaveLength(3);
  });
});
