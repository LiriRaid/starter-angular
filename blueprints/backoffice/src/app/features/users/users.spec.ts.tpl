import { SaTooltip } from '@shared/components/sa-tooltip/sa-tooltip.directive';
import { SaTable } from '@shared/components';
import { By } from '@angular/platform-browser';
import { TestBed } from '@angular/core/testing';
import { Users } from './users';
import { UsersService } from './users.service';
import { SessionService } from '@core/session/session.service';
import { PresenceService } from '@core/presence/presence.service';
import { PRESENCE_TRANSPORT } from '@core/presence/presence.transport';
import { InMemoryPresenceTransport } from '@core/presence/in-memory-presence.transport';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';

describe('pantalla de usuarios', () => {
  const api = {
    users: vi.fn().mockResolvedValue({ items: [{ id: 'u1', name: 'Ana', email: 'ana@example.test', avatarUrl: 'https://lh3.googleusercontent.com/ana', active: true, roles: ['editor'], roleNames: ['Editor'] }], total: 1 }),
    roles: vi.fn().mockResolvedValue([{ id: 'editor', name: 'Editor', isSystem: false, color: 'violet', permissions: ['backoffice.access'] }]),
    saveUser: vi.fn().mockResolvedValue({ ok: true }),
  };
  const session = { hasPermission: () => true, check: vi.fn().mockResolvedValue(true), user: () => ({ id: 'u1', name: 'Ana', email: 'ana@example.test', avatarUrl: 'https://lh3.googleusercontent.com/session' }), roles: () => [{ id: 'administrator', name: 'Administrador' }] };

  beforeEach(() => {
    vi.clearAllMocks();
    TestBed.configureTestingModule({
      imports: [Users],
      providers: [
        { provide: UsersService, useValue: api },
        { provide: SessionService, useValue: session },
      ],
    });
  });

  it('arranca con diez filas y pide tantas como se elijan, desde la primera página', async () => {
    const fixture = TestBed.createComponent(Users);
    await fixture.whenStable();
    const table = fixture.debugElement.query(By.directive(SaTable)).componentInstance as SaTable;
    expect([table.pageSize(), table.pageOptions()]).toEqual([10, [10, 25, 50]]);
    table.setPageSize(25);
    await fixture.whenStable();
    expect(api.users).toHaveBeenLastCalledWith(0, { q: '', status: '', role: '' }, 25);
  });

  it('dice si cada cuenta está activa en una etiqueta con el color de su estado', async () => {
    const ana = { id: 'u1', name: 'Ana', email: 'ana@example.test', avatarUrl: null, active: true, roles: [] };
    api.users.mockResolvedValueOnce({ items: [ana, { ...ana, id: 'u2', name: 'Bea', active: false }], total: 2 });
    const fixture = TestBed.createComponent(Users);
    await fixture.whenStable();
    const chips = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll<HTMLElement>('td[data-field="active"] sa-chip'), (chip) => [chip.textContent!.trim(), chip.style.getPropertyValue('--sa-chip-color')]);
    expect(chips).toEqual([['Activo', 'var(--app-status-online)'], ['Inactivo', 'var(--app-status-away)']]);
  });

  it('muestra los usuarios de Auth con su avatar de perfil, un botón de editar compacto y real, y sin pestañas', async () => {
    const fixture = TestBed.createComponent(Users);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(api.users).toHaveBeenCalledWith(0, { q: '', status: '', role: '' }, 10);
    expect(element.querySelector('sa-avatar img')?.getAttribute('src')).toBe('https://lh3.googleusercontent.com/ana');
    expect(element.querySelector('sa-avatar img')?.getAttribute('referrerpolicy')).toBe('no-referrer');
    expect(element.querySelector('sa-tabs')).toBeNull();
    expect(element.querySelector('sa-button button[aria-label="Editar acceso de Ana"]')?.textContent?.trim()).toBe('');
    // El globo dice solo «Editar»: el nombre es para el lector de pantalla.
    const edit = fixture.debugElement.queryAll(By.directive(SaTooltip)).find((entry) => entry.nativeElement.querySelector('button[aria-label="Editar acceso de Ana"]'));
    expect(edit?.injector.get(SaTooltip).content()).toBe('Editar');
    expect(element.textContent).toContain('Ana');
    expect(element.textContent).toContain('Editor');
  });

  it('usa el avatar del perfil de Auth con sesión cuando el resultado de la lista aún no se migró', async () => {
    api.users.mockResolvedValueOnce({ items: [{ id: 'u1', name: 'Ana', email: 'ana@example.test', avatarUrl: null, active: true, roles: ['administrator'] }], total: 1 });
    const fixture = TestBed.createComponent(Users);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelector('sa-avatar img')?.getAttribute('src')).toBe('https://lh3.googleusercontent.com/session');
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Administrador');
  });

  it('dibuja los dos avatares de administrador desde la lista de usuarios de Auth', async () => {
    api.users.mockResolvedValueOnce({ items: [
      { id: 'u1', name: 'Ana', email: 'ana@example.test', avatarUrl: 'https://lh3.googleusercontent.com/ana', active: true, roles: ['administrator'] },
      { id: 'u2', name: 'Bea', email: 'bea@example.test', avatarUrl: 'https://lh3.googleusercontent.com/bea', active: true, roles: ['administrator'] },
    ], total: 2 });
    const fixture = TestBed.createComponent(Users);
    await fixture.whenStable();
    const avatars = [...(fixture.nativeElement as HTMLElement).querySelectorAll<HTMLImageElement>('sa-avatar img')];
    expect(avatars.map((avatar) => avatar.getAttribute('src'))).toEqual([
      'https://lh3.googleusercontent.com/ana',
      'https://lh3.googleusercontent.com/bea',
    ]);
  });

  it('carga los roles solo al abrir el editor de acceso y pone las acciones en el pie del modal', async () => {
    const fixture = TestBed.createComponent(Users);
    await fixture.whenStable();
    expect(api.roles).not.toHaveBeenCalled();
    const assign = [...(fixture.nativeElement as HTMLElement).querySelectorAll<HTMLButtonElement>('sa-button button')].find((button) => button.textContent?.includes('Asignar acceso'));
    assign?.click();
    await fixture.whenStable();
    fixture.detectChanges();
    expect(api.roles).toHaveBeenCalledTimes(1);
    const modal = document.querySelector('.sa-modal');
    expect(modal?.querySelector('.access-editor')).toBeNull();
    expect(modal?.querySelector('.sa-modal-footer')?.textContent?.replace(/\s+/g, '')).toBe('CancelarGuardaracceso');
  });

  it('no pide roles sin roles.read y ofrece reintentar cuando falla la API', async () => {
    TestBed.overrideProvider(SessionService, { useValue: { hasPermission: (code: string) => code === 'users.read' } });
    api.users.mockRejectedValueOnce(new Error('No tienes permiso para esta acción.'));
    const fixture = TestBed.createComponent(Users);
    await fixture.whenStable();
    expect(api.roles).not.toHaveBeenCalled();
    expect(fixture.nativeElement.textContent).toContain('Reintentar');
  });

  const summary = { total: 3, active: 2, administrators: 1, roles: [{ id: 'administrator', name: 'Administrador', users: 1 }, { id: 'editor', name: 'Editor', users: 2 }] };

  it('resume todas las cuentas sobre la lista', async () => {
    api.users.mockResolvedValueOnce({ items: [], total: 0, summary });
    const fixture = TestBed.createComponent(Users);
    await fixture.whenStable();
    const cards = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('.admin-kpi-card')).map((card) => Array.from(card.querySelectorAll('span.truncate')).map((part) => part.textContent!.trim()).join(' '));
    expect(cards).toEqual(['Con acceso 3 2 activas', 'Activas 2 1 sin acceso', 'Administradores 1 Con control total', 'Roles en uso 2 Administrador, Editor']);
  });

  it('dibuja las filas anunciadas mientras carga la lista', async () => {
    TestBed.inject(SkeletonHintsStore).set({ users: { rows: 3, 'rows:0:name': 400 } });
    api.users.mockReturnValueOnce(new Promise(() => undefined));
    const fixture = TestBed.createComponent(Users);
    fixture.detectChanges();
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelectorAll('tbody tr[data-sk-row]')).toHaveLength(3);
    expect(element.querySelector('.sa-table-container')!.classList).toContain('sa-skr-loading');
    expect(element.querySelector('.admin-kpi-grid')!.classList).toContain('sa-skr-loading');
  });

  it('filtra desde la primera página y limpia los filtros', async () => {
    api.users.mockResolvedValue({ items: [], total: 0, summary });
    const fixture = TestBed.createComponent(Users);
    await fixture.whenStable();
    const users = fixture.componentInstance;
    await users.page(2, 10);
    await users.filter({ status: 'inactive' });
    expect(api.users).toHaveBeenLastCalledWith(0, { q: '', status: 'inactive', role: '' }, 10);
    await users.filter({ role: 'editor' });
    expect(api.users).toHaveBeenLastCalledWith(0, { q: '', status: 'inactive', role: 'editor' }, 10);
    await users.clearFilters();
    expect(api.users).toHaveBeenLastCalledWith(0, { q: '', status: '', role: '' }, 10);
  });

  it('dimensiona las barras de los indicadores con las cifras reales que anunció la API', async () => {
    TestBed.inject(SkeletonHintsStore).set({ users: { summary: 1, 'summary:0:total': 12, 'summary:0:active': 10, 'summary:0:administrators': 2, roles: 1, 'roles:0:name': 600 } });
    api.users.mockReturnValueOnce(new Promise(() => undefined));
    const fixture = TestBed.createComponent(Users);
    fixture.detectChanges();
    await fixture.whenStable();
    const values = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('.admin-kpi-card [data-sk-dynamic]'));
    expect(values.map((part) => part.textContent!.trim()).slice(0, 7)).toEqual(['12', '10 activas', '10', '2 sin acceso', '2', 'Con control total', '1']);
    expect(values.every((part) => !(part as HTMLElement).style.getPropertyValue('--sk-w'))).toBe(true);
  });

  it('muestra un guion, no las cifras de relleno, cuando la lista no se puede cargar', async () => {
    api.users.mockRejectedValueOnce(new Error('No se pudo'));
    const fixture = TestBed.createComponent(Users);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelector('.admin-kpi-card [data-sk-dynamic]')!.textContent!.trim()).toBe('—');
  });

  it('muestra si cada cuenta está conectada', async () => {
    TestBed.overrideProvider(PRESENCE_TRANSPORT, { useValue: new InMemoryPresenceTransport({ userId: 'yo', peers: [{ userId: 'u1', status: 'busy' }] }) });
    TestBed.inject(PresenceService).start();
    api.users.mockResolvedValueOnce({ items: [{ id: 'u1', name: 'Ana', email: 'a@example.test', avatarUrl: null, active: true, roles: [] }, { id: 'u2', name: 'Bea', email: 'b@example.test', avatarUrl: null, active: true, roles: [] }], total: 2 });
    const fixture = TestBed.createComponent(Users);
    await fixture.whenStable();
    const avatars = fixture.debugElement.queryAll((node) => node.name === 'sa-avatar').map((node) => node.componentInstance as { presenceStatus(): string; mode(): string });
    expect(avatars.map((avatar) => avatar.mode())).toEqual(['presence', 'presence']);
    expect(avatars.map((avatar) => avatar.presenceStatus())).toEqual(['busy', 'invisible']);
    TestBed.inject(PresenceService).stop();
  });

  it('vuelve a buscar el mismo texto tras limpiar, y nunca envía más de 80 caracteres', async () => {
    api.users.mockResolvedValue({ items: [], total: 0 });
    const fixture = TestBed.createComponent(Users);
    await fixture.whenStable();
    const users = fixture.componentInstance;
    const wait = () => new Promise((resolve) => setTimeout(resolve, 350));
    users.search.setValue('ana');
    await wait();
    await users.clearFilters();
    users.search.setValue('ana');
    await wait();
    expect(api.users).toHaveBeenLastCalledWith(0, { q: 'ana', status: '', role: '' }, 10);
    users.search.setValue('a'.repeat(120));
    await wait();
    expect((api.users.mock.lastCall as [number, { q: string }])[1].q).toHaveLength(80);
  });
});
