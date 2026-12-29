import { signal } from '@angular/core';
import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { provideRouter, Router } from '@angular/router';

import { AccountService, RETURN_KEY, type Customer } from '@shared/account/account.service';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { sanitizeStoreDocument } from '@shared/storefront/store-document';
import { SignIn } from './sign-in';

describe('SignIn', () => {
  const customer = signal<Customer | null | undefined>(null);
  const account = {
    customer,
    start: vi.fn(async () => undefined),
    requestCode: vi.fn(async (_email: string) => undefined),
    verifyCode: vi.fn(async (_email: string, _code: string) => undefined),
    signInWithGoogle: vi.fn(async () => undefined),
    signOut: vi.fn(async () => undefined),
    saveName: vi.fn(async (_name: string) => undefined),
  };
  const design = sanitizeStoreDocument({}).storeDesign;
  const store = { design: signal(design), look: signal({ theme: design.theme, mode: 'light', palette: { primary: [], surface: [] } }), setMode: vi.fn() };
  let fixture: ComponentFixture<SignIn>;
  let go: ReturnType<typeof vi.spyOn>;
  const element = (): HTMLElement => fixture.nativeElement;
  const type = (selector: string, value: string): void => {
    const input = element().querySelector<HTMLInputElement>(selector)!;
    input.value = value;
    input.dispatchEvent(new Event('input'));
  };
  const submit = async (): Promise<void> => {
    element().querySelector('form')!.dispatchEvent(new Event('submit'));
    await fixture.whenStable();
  };

  beforeEach(async () => {
    vi.clearAllMocks();
    sessionStorage.clear();
    customer.set(null);
    await TestBed.configureTestingModule({ imports: [SignIn], providers: [provideRouter([]), { provide: AccountService, useValue: account }, { provide: StorefrontService, useValue: store }] }).compileComponents();
    go = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    fixture = TestBed.createComponent(SignIn);
    await fixture.whenStable();
  });

  it('ofrece Google y el código por correo a quien no ha iniciado sesión', () => {
    expect(element().textContent).toContain('Continuar con Google');
    expect(element().querySelector('#account-email')).not.toBeNull();
    expect(element().querySelector('#account-code')).toBeNull();
    expect(account.start).toHaveBeenCalled();
  });

  it('queda en el centro de la página, un poco más ancha que el resto de la cuenta', () => {
    expect(element().querySelector('.store-page-body')?.hasAttribute('data-centered')).toBe(true);
  });

  it('da al botón que borra los datos todo el ancho', () => {
    expect(element().querySelector('.account-clear .account-clear__button')?.classList).toContain('w-full');
  });

  // Con el código por correo la cuenta no trae nombre, y en el panel quedaba «Sin nombre».
  it('pide el nombre a una cuenta que no lo tiene, lo guarda y solo entonces sigue', async () => {
    customer.set({ id: 'u1', email: 'ana@example.test', name: '' });
    await fixture.whenStable();
    expect(go).not.toHaveBeenCalled();
    type('#account-name', ' ');
    await submit();
    expect(account.saveName).not.toHaveBeenCalled();
    type('#account-name', ' Ana López ');
    await submit();
    expect(account.saveName).toHaveBeenCalledWith('Ana López');
    customer.set({ id: 'u1', email: 'ana@example.test', name: 'Ana López' });
    await fixture.whenStable();
    expect(go).toHaveBeenCalledWith('/profile', { replaceUrl: true });
  });

  it('pide el código de un correo escrito, y luego deja escribirlo', async () => {
    type('#account-email', 'ana@example.test');
    await submit();
    expect(account.requestCode).toHaveBeenCalledWith('ana@example.test');
    expect(element().querySelector('sa-input #account-code')?.getAttribute('inputmode')).toBe('numeric');
    type('#account-code', '123456');
    await submit();
    expect(account.verifyCode).toHaveBeenCalledWith('ana@example.test', '123456');
  });

  it('no pide código sin un correo válido', async () => {
    type('#account-email', 'ana');
    await submit();
    expect(account.requestCode).not.toHaveBeenCalled();
    expect(element().querySelector('[role="alert"]')?.textContent).toContain('correo');
  });

  it('dice por qué falló y conserva lo escrito', async () => {
    account.requestCode.mockRejectedValueOnce(new Error('Pediste demasiados códigos.'));
    type('#account-email', 'ana@example.test');
    await submit();
    expect(element().querySelector('[role="alert"]')?.textContent).toContain('Pediste demasiados códigos.');
    expect(element().querySelector('#account-code')).toBeNull();
  });

  it('va al perfil tras iniciar sesión, o vuelve a lo que se estaba haciendo', async () => {
    customer.set({ id: 'u1', email: 'ana@example.test', name: 'Ana' });
    await fixture.whenStable();
    expect(go).toHaveBeenLastCalledWith('/profile', { replaceUrl: true });
    customer.set(null);
    await fixture.whenStable();
    sessionStorage.setItem(RETURN_KEY, '/shopping-cart/checkout');
    customer.set({ id: 'u1', email: 'ana@example.test', name: 'Ana' });
    await fixture.whenStable();
    expect(go).toHaveBeenLastCalledWith('/shopping-cart/checkout', { replaceUrl: true });
    customer.set(null);
    await fixture.whenStable();
    sessionStorage.setItem(RETURN_KEY, 'https://otro.test');
    customer.set({ id: 'u1', email: 'ana@example.test', name: 'Ana' });
    await fixture.whenStable();
    expect(go).toHaveBeenLastCalledWith('/profile', { replaceUrl: true });
  });

  it('ofrece a un visitante sin sesión borrar los datos de la tienda, conservando el carrito', async () => {
    vi.stubGlobal('fetch', vi.fn(async () => new Response(null, { status: 204 })));
    expect(element().textContent).toContain('tu carrito se queda');
    Array.from(element().querySelectorAll('button')).find((button) => button.textContent?.includes('Borrar datos de '))!.click();
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(element().querySelector('[data-cleared]')?.textContent).toContain('Listo');
    });
    vi.unstubAllGlobals();
  });
});
