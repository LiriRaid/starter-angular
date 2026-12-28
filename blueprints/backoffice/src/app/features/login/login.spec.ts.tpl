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

  it('explica que otro dispositivo tomó el control', async () => {
    TestBed.configureTestingModule({ providers: [provideSampleData(), { provide: ActivatedRoute, useValue: { snapshot: { queryParamMap: convertToParamMap({ error: 'replaced' }) } } }] });
    const fixture = TestBed.createComponent(Login);
    await fixture.whenStable();
    expect(fixture.nativeElement.querySelector('[role="alert"]').textContent).toContain('Tu sesión se cerró desde otro dispositivo.');
    expect(fixture.nativeElement.querySelector('__PREFIX__-session-takeover')).toBeNull();
  });

  it('pide el correo y la contraseña, con Google como la otra forma de entrar', async () => {
    const { element } = await create();
    expect(element.querySelector('h1')?.textContent).toContain('Bienvenido de nuevo');
    expect(element.querySelector('#login-email')).not.toBeNull();
    expect(element.querySelector('#login-password')).not.toBeNull();
    expect(element.textContent).toContain('Continuar con Google');
  });

  it('dice que es la sesión de ejemplo y ofrece ir directo al inicio del proyecto', async () => {
    const { element, navigate } = await create();
    expect(element.querySelector('.sample-notice')?.textContent).toContain('Modo de ejemplo');
    const button = Array.from(element.querySelectorAll('button')).find((each) => each.textContent?.includes('Ir al inicio del proyecto'))!;
    button.click();
    await vi.waitFor(() => expect(navigate).toHaveBeenCalledWith('/home'));
    expect(TestBed.inject(SessionService).signedIn()).toBe(true);
  });

  it('inicia sesión con el formulario y entra al panel', async () => {
    const { fixture, navigate } = await create();
    const login = fixture.componentInstance as unknown as { form: { setValue(value: object): void }; submit(): Promise<void> };
    login.form.setValue({ email: 'ana@ejemplo.com', password: 'secreta', remember: true });
    await login.submit();
    expect(navigate).toHaveBeenCalledWith('/home');
  });

  it('no envía un formulario incompleto', async () => {
    const { fixture } = await create();
    const signIn = vi.spyOn(TestBed.inject(SessionService), 'signIn');
    await (fixture.componentInstance as unknown as { submit(): Promise<void> }).submit();
    expect(signIn).not.toHaveBeenCalled();
  });

  it('explica que la sesión se cerró porque otro dispositivo la tomó', async () => {
    const { element } = await create({ error: 'replaced' });
    expect(element.querySelector('.login-error')?.textContent).toContain('desde otro dispositivo');
  });
});
