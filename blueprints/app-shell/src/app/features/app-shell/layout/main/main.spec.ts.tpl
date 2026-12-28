import { ComponentFixture, TestBed } from '@angular/core/testing';
import { signal } from '@angular/core';
import { Router } from '@angular/router';
import { SESSION_LOST } from '@core/http/api-request';
import { PresenceService } from '@core/presence/presence.service';
import { SessionService } from '@core/session/session.service';
import { provideSampleData } from '../../../../data.providers';
import { Main } from './main';
import { LayoutService } from '../../services/layout.service';
import { SidebarStatus } from '../enums/sidebar-status.enum';

class LayoutServiceMock {
  readonly state = signal(SidebarStatus.EXPANDED);
}

describe('Main', () => {
  let fixture: ComponentFixture<Main>;

  beforeEach(async () => {
    TestBed.overrideComponent(Main, { set: { imports: [], template: '' } });
    await TestBed.configureTestingModule({
      imports: [Main],
      providers: [provideSampleData(), { provide: LayoutService, useClass: LayoutServiceMock }],
    }).compileComponents();
    fixture = TestBed.createComponent(Main);
    fixture.detectChanges();
  });

  afterEach(() => sessionStorage.clear());

  it('exposes the sidebar status enum to the template', () => {
    expect(fixture.componentInstance.SidebarStatus.COLLAPSED).toBe(SidebarStatus.COLLAPSED);
  });

  it('checks the session when the tab comes back or a request loses it, and leaves if it is over', async () => {
    const check = vi.spyOn(TestBed.inject(SessionService), 'check').mockResolvedValue(false);
    const navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    const settle = () => new Promise((resolve) => setTimeout(resolve));
    for (const [target, name] of [[window, 'focus'], [document, 'visibilitychange'], [window, SESSION_LOST]] as const) {
      target.dispatchEvent(new Event(name));
      await settle();
    }
    expect(check).toHaveBeenCalled();
    expect(navigate).toHaveBeenLastCalledWith('/login');
  });

  it('stays while the session is still good', async () => {
    await TestBed.inject(SessionService).signIn({ email: 'admin@ejemplo.com', password: 'x', remember: false });
    const navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    window.dispatchEvent(new Event('focus'));
    await new Promise((resolve) => setTimeout(resolve));
    expect(navigate).not.toHaveBeenCalled();
  });

  it('announces presence while the shell is open, and stops on leaving', () => {
    const stop = vi.spyOn(TestBed.inject(PresenceService), 'stop');
    fixture.destroy();
    expect(stop).toHaveBeenCalled();
  });
});
