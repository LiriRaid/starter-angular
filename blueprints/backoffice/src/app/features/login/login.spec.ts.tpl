import { TestBed } from '@angular/core/testing';
import { ActivatedRoute, Router, convertToParamMap, provideRouter } from '@angular/router';

import { SessionService } from '@core/session/session.service';
import { provideSampleData } from '../../data.providers';
import { Login } from './login';

describe('Login', () => {
  const create = async (query: Record<string, string> = {}) => {
    TestBed.configureTestingModule({
      imports: [Login],
      providers: [provideSampleData(), provideRouter([]), { provide: ActivatedRoute, useValue: { snapshot: { queryParamMap: convertToParamMap(query) } } }],
    });
    const navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    const fixture = TestBed.createComponent(Login);
    await fixture.whenStable();
    return { fixture, element: fixture.nativeElement as HTMLElement, navigate };
  };

  it('explains that another device took over', async () => {
    TestBed.configureTestingModule({ providers: [provideSampleData(), { provide: ActivatedRoute, useValue: { snapshot: { queryParamMap: convertToParamMap({ error: 'replaced' }) } } }] });
    const fixture = TestBed.createComponent(Login);
    await fixture.whenStable();
    expect(fixture.nativeElement.querySelector('[role="alert"]').textContent).toContain('Tu sesión se cerró desde otro dispositivo.');
    expect(fixture.nativeElement.querySelector('__PREFIX__-session-takeover')).toBeNull();
  });

  it('asks for the email and the password, with Google as the other way in', async () => {
    const { element } = await create();
    expect(element.querySelector('h1')?.textContent).toContain('Bienvenido de nuevo');
    expect(element.querySelector('#login-email')).not.toBeNull();
    expect(element.querySelector('#login-password')).not.toBeNull();
    expect(element.textContent).toContain('Continuar con Google');
  });

  it('says it is the sample session and offers to go straight to the start of the project', async () => {
    const { element, navigate } = await create();
    expect(element.querySelector('.sample-notice')?.textContent).toContain('Modo de ejemplo');
    const button = Array.from(element.querySelectorAll('button')).find((each) => each.textContent?.includes('Ir al inicio del proyecto'))!;
    button.click();
    await vi.waitFor(() => expect(navigate).toHaveBeenCalledWith('/home'));
    expect(TestBed.inject(SessionService).signedIn()).toBe(true);
  });

  it('signs in with the form and enters the panel', async () => {
    const { fixture, navigate } = await create();
    const login = fixture.componentInstance as unknown as { form: { setValue(value: object): void }; submit(): Promise<void> };
    login.form.setValue({ email: 'ana@ejemplo.com', password: 'secreta', remember: true });
    await login.submit();
    expect(navigate).toHaveBeenCalledWith('/home');
  });

  it('does not send an incomplete form', async () => {
    const { fixture } = await create();
    const signIn = vi.spyOn(TestBed.inject(SessionService), 'signIn');
    await (fixture.componentInstance as unknown as { submit(): Promise<void> }).submit();
    expect(signIn).not.toHaveBeenCalled();
  });

  it('explains that the session was closed because another device took it', async () => {
    const { element } = await create({ error: 'replaced' });
    expect(element.querySelector('.login-error')?.textContent).toContain('desde otro dispositivo');
  });
});
