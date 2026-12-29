import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, Router } from '@angular/router';
import { NAV_APP_NAME_TOKEN } from '@core/navigation/navigation.tokens';
import { signal } from '@angular/core';
import { SessionService } from '@core/session/session.service';
import type { SessionUser as AdminIdentity } from '@core/session/session.source';

import { UserMenu } from './user-menu';

describe('UserMenu', () => {
  let fixture: ComponentFixture<UserMenu>;
  let component: UserMenu;
  const user = signal<AdminIdentity | null>(null);
  const signOut = vi.fn();

  beforeEach(async () => {
    user.set({ id: 'test', name: 'Ana María López', email: 'ana@example.test', avatarUrl: null });
    signOut.mockReset();
    TestBed.overrideComponent(UserMenu, {
      set: {
        imports: [],
        template: '',
      },
    });

    await TestBed.configureTestingModule({
      imports: [UserMenu],
      providers: [provideRouter([]), { provide: NAV_APP_NAME_TOKEN, useValue: 'inventory' }, { provide: SessionService, useValue: { user, roles: () => [{ id: 'administrator', name: 'Administrador' }], isAdmin: () => true, signingOut: () => false, signOut } }],
    }).compileComponents();

    fixture = TestBed.createComponent(UserMenu);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('crea el componente', () => {
    expect(component).toBeTruthy();
  });

  it('construye las iniciales con la primera y la última palabra del nombre', () => {
    expect(component.userInitials()).toBe('AL');

    user.update((profile) => ({ ...profile!, name: 'ana' }));
    expect(component.userInitials()).toBe('AN');

    user.update((profile) => ({ ...profile!, name: '  ' }));
    expect(component.userInitials()).toBe('?');
  });

  it('abre la página de preferencias de diseño, incluso sin un popover dibujado', () => {
    const navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);

    component.openPreferences();

    expect(navigate).toHaveBeenCalledWith('/preference-design');
  });

  it('muestra el perfil autenticado y la versión de la app, no un usuario de ejemplo', () => {
    expect(component.userEmail()).toBe('ana@example.test');
    expect(component.version).toBe('1.0');
  });
  it('vuelve al inicio de sesión solo cuando el servidor confirma la salida', async () => {
    const navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    signOut.mockResolvedValueOnce(false);
    await component.signOut();
    expect(navigate).not.toHaveBeenCalled();
    expect(component.logoutError()).not.toBe('');
    signOut.mockResolvedValueOnce(true);
    await component.signOut();
    expect(navigate).toHaveBeenCalledWith('/login', { replaceUrl: true });
  });
});
