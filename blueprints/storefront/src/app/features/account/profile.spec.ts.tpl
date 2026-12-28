import { signal } from '@angular/core';
import { CatalogSource } from '@shared/catalog/catalog.source';
import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { provideRouter, Router } from '@angular/router';

import { AccountService, type Customer } from '@shared/account/account.service';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { sanitizeStoreDocument } from '@shared/storefront/store-document';
import { Location } from '@angular/common';

import { OrdersService } from '@shared/orders/orders.service';
import { Profile } from './profile';

describe('Profile', () => {
  const customer = signal<Customer | null | undefined>(null);
  const account = {
    customer,
    start: vi.fn(async () => undefined),
    requestCode: vi.fn(async (_email: string) => undefined),
    verifyCode: vi.fn(async (_email: string, _code: string) => undefined),
    signInWithGoogle: vi.fn(async () => undefined),
    signOut: vi.fn(async () => undefined),
    photoUrl: vi.fn(async (): Promise<string | null> => null),
    uploadPhoto: vi.fn(async (_file: File) => undefined),
    removePhoto: vi.fn(async () => undefined),
  };
  const design = sanitizeStoreDocument({}).storeDesign;
  const store = { design: signal(design), look: signal({ theme: design.theme, mode: 'light', palette: { primary: [], surface: [] } }), setMode: vi.fn() };
  const orders = {
    addresses: vi.fn(async (): Promise<Record<string, unknown>[]> => []),
    saveAddress: vi.fn(async (details: Record<string, string>, id: string | null) => [{ ...details, id: id ?? 'a1', isDefault: true }]),
    setDefaultAddress: vi.fn(async (id: string) => [{ ...saved, id: 'a1', isDefault: false }, { ...other, id, isDefault: true }]),
    deleteAddress: vi.fn(async () => [{ ...saved, id: 'a1', isDefault: true }]),
    hint: vi.fn(async () => ({ orders: 0, profile: false, addresses: 0 })),
  };
  let fixture: ComponentFixture<Profile>;
  let go: ReturnType<typeof vi.spyOn>;
  let replace: ReturnType<typeof vi.spyOn>;
  const element = (): HTMLElement => fixture.nativeElement;
  const type = (selector: string, value: string): void => {
    const input = element().querySelector<HTMLInputElement>(selector)!;
    input.value = value;
    input.dispatchEvent(new Event('input'));
  };
  const button = (text: string) => Array.from(element().querySelectorAll('button')).find((entry) => entry.textContent?.trim() === text)!;
  const saved = { name: 'Ana López', phone: '+1 555 010 0123', region: 'Centro', city: 'Ciudad Norte', address: 'Calle uno' };
  const other = { ...saved, name: 'Doña Luz', address: 'Calle dos' };
  const main = { ...saved, id: 'a1', isDefault: true };
  const icon = (label: string) => element().querySelector<HTMLButtonElement>(`button[aria-label="${label}"]`)!;

  beforeEach(async () => {
    vi.clearAllMocks();
    sessionStorage.clear();
    customer.set(undefined);
    await TestBed.configureTestingModule({
      imports: [Profile],
      providers: [provideRouter([]), { provide: AccountService, useValue: account }, { provide: StorefrontService, useValue: store }, { provide: OrdersService, useValue: orders }, { provide: CatalogSource, useValue: { cartProducts: async () => [] } }],
    }).compileComponents();
    go = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    replace = vi.spyOn(TestBed.inject(Location), 'replaceState');
    fixture = TestBed.createComponent(Profile);
    await fixture.whenStable();
  });

  const signIn = async (addresses: Record<string, unknown>[], name = ''): Promise<void> => {
    orders.addresses.mockResolvedValueOnce(addresses);
    customer.set({ id: 'u1', email: 'ana@example.test', name });
    await fixture.whenStable();
    await vi.waitFor(() => expect(element().querySelector('.address-add, .address-card strong')).not.toBeNull());
    await fixture.whenStable();
  };

  it('dibuja la página entera mientras se lee la sesión, y manda a iniciar sesión a quien no la tiene', async () => {
    expect(element().querySelector('[role="status"]')!.textContent).toContain('Cargando tu cuenta');
    expect(element().querySelector('.profile-rest')!.textContent).toContain('Datos de entrega');
    // Lo que es texto fijo se ve tal cual mientras se lee la sesión.
    // Mientras no se sepa que hay alguna, el texto fijo se ve.
    expect(element().querySelector('.profile-rest')!.textContent).toContain('Agrega una dirección y tus pedidos salen con ella.');
    // Lo de abajo es lo mismo que después, solo que sin poderse tocar; y el botón de la foto, con su forma exacta.
    expect(element().querySelector('.profile-rest')!.hasAttribute('inert')).toBe(true);
    expect(element().querySelector('.profile-card [data-sk-box] sa-button')!.textContent).toContain('Subir foto');
    expect(orders.addresses).not.toHaveBeenCalled();
    expect(element().querySelector('.profile-rest')!.textContent).toContain('Mis pedidos');
    customer.set(null);
    await fixture.whenStable();
    expect(go).toHaveBeenCalledWith('/sign-in', { replaceUrl: true });
  });

  it('ofrece añadir una dirección a quien no tiene ninguna, con el nombre de la cuenta', async () => {
    await signIn([], 'Gonzalo Castro');
    expect(element().querySelector('#profile-name')).toBeNull();
    expect(replace).toHaveBeenCalledWith('/profile/gonzalo-castro');
    button('Agregar dirección').click();
    await fixture.whenStable();
    expect(element().querySelector<HTMLInputElement>('#profile-name')!.value).toBe('Gonzalo Castro');
    expect(button('Cancelar')).toBeUndefined();
  });

  it('dibuja tantas tarjetas de dirección como anunció la API', async () => {
    orders.hint.mockResolvedValueOnce({ orders: 0, profile: true, addresses: 2 });
    orders.addresses.mockReturnValueOnce(new Promise(() => undefined));
    customer.set({ id: 'u1', email: 'ana@example.test' });
    await vi.waitFor(() => expect(element().querySelectorAll('.my-profile .address-card [data-sk-dynamic]')).toHaveLength(6));
    expect(element().querySelector('#profile-city')).toBeNull();
  });

  it('muestra la dirección principal con su etiqueta, nombra la página por ella y la edita', async () => {
    await signIn([main]);
    expect(replace).toHaveBeenCalledWith('/profile/ana-lopez');
    expect(element().querySelector('.address-chip')!.textContent).toContain('Predeterminada');
    expect(element().querySelector('.address-card')!.textContent).toContain('+1 555 010 0123');
    icon('Editar dirección').click();
    await fixture.whenStable();
    type('#profile-city', ' El Progreso ');
    element().querySelector('form[aria-label="Datos de entrega"]')!.dispatchEvent(new Event('submit'));
    await fixture.whenStable();
    expect(orders.saveAddress).toHaveBeenCalledWith({ ...saved, city: 'El Progreso' }, 'a1');
    expect(element().querySelector('#profile-name')).toBeNull();
  });

  it('marca otra como principal con su estrella, y pregunta antes de eliminar', async () => {
    await signIn([main, { ...other, id: 'a2', isDefault: false }]);
    icon('Usar como predeterminada').click();
    await fixture.whenStable();
    expect(orders.setDefaultAddress).toHaveBeenCalledWith('a2');
    expect(replace).toHaveBeenCalledWith('/profile/dona-luz');
    icon('Borrar dirección').click();
    await fixture.whenStable();
    expect(orders.deleteAddress).not.toHaveBeenCalled();
    button('Sí, borrar').click();
    await fixture.whenStable();
    expect(orders.deleteAddress).toHaveBeenCalledWith('a1');
  });

  it('conserva el nombre de la cuenta, sea de quien sea la dirección principal', async () => {
    await signIn([{ ...main, name: 'Doña Luz' }], 'Ana López');
    expect(element().querySelector('.profile-who strong')!.textContent).toBe('Ana López');
    expect(replace).toHaveBeenLastCalledWith('/profile/ana-lopez');
  });

  it('añade otra dirección sin tocar la que hay', async () => {
    await signIn([main]);
    button('Agregar dirección').click();
    await fixture.whenStable();
    expect(button('Cancelar')).not.toBeUndefined();
    button('Cancelar').click();
    await fixture.whenStable();
    expect(element().querySelector('#profile-city')).toBeNull();
    expect(orders.saveAddress).not.toHaveBeenCalled();
  });

  it('muestra un teléfono guardado sin código de país como se marca, con su bandera', async () => {
    await signIn([{ ...main, phone: '(555) 010-0123' }]);
    const card = element().querySelector('.address-card')!;
    expect(card.textContent).toContain('+1 555 010 0123');
    expect(card.querySelector('use')!.getAttribute('href')).toBe('assets/flags-sprite.svg#fi-us');
  });

  it('no toma una lectura fallida por no tener datos, y deja intentarlo otra vez', async () => {
    orders.addresses.mockRejectedValueOnce(new Error('sin red'));
    customer.set({ id: 'u1', email: 'ana@example.test' });
    await fixture.whenStable();
    await vi.waitFor(() => expect(element().querySelector('.my-profile [role="alert"]')).not.toBeNull());
    orders.addresses.mockResolvedValueOnce([main]);
    button('Reintentar').click();
    await fixture.whenStable();
    expect(element().querySelector('.my-profile')!.textContent).toContain('Ana López');
  });

  const choose = async (name: string): Promise<File> => {
    const input = element().querySelector<HTMLInputElement>('.profile-card input[type="file"]')!;
    const file = new File(['x'], name, { type: 'image/png' });
    Object.defineProperty(input, 'files', { value: [file], configurable: true });
    input.dispatchEvent(new Event('change'));
    await fixture.whenStable();
    return file;
  };

  it('muestra la foto de Google hasta que se sube otra, y vuelve a ella cuando se quita', async () => {
    const google = 'https://lh3.googleusercontent.com/a/ana=s96-c';
    const shown = () => element().querySelector('.profile-photo img')?.getAttribute('src');
    customer.set({ id: 'u1', email: 'ana@example.test', name: 'Ana López', googlePhoto: google });
    await fixture.whenStable();
    expect(shown()).toBe(google);
    expect(element().querySelector('.profile-note')!.textContent).toContain('solo cambia aquí');
    expect(button('Cambiar foto')).not.toBeUndefined();
    expect(button('Eliminar foto')).toBeUndefined();
    expect(button('Volver a la foto de Google')).toBeUndefined();

    account.photoUrl.mockResolvedValue('https://files.test/avatar');
    customer.set({ id: 'u1', email: 'ana@example.test', name: 'Ana L.', googlePhoto: google });
    await fixture.whenStable();
    await vi.waitFor(() => expect(shown()).toBe('https://files.test/avatar'));
    expect(element().querySelector('.profile-note')).toBeNull();
    button('Volver a la foto de Google').click();
    await fixture.whenStable();
    button('Sí, volver').click();
    await vi.waitFor(() => expect(shown()).toBe(google));
    expect(account.removePhoto).toHaveBeenCalled();
    account.photoUrl.mockResolvedValue(null);
  });

  it('muestra la foto elegida antes de guardarla, la guarda y deja quitarla', async () => {
    Object.assign(URL, { createObjectURL: vi.fn(() => 'blob:elegida'), revokeObjectURL: vi.fn() });
    await signIn([main]);
    expect(element().querySelector('.profile-photo')!.textContent!.trim()).toBe('AL');
    expect(button('Eliminar foto')).toBeUndefined();
    await choose('yo.png');
    // Se ve como quedaría, y todavía no se sube.
    expect(element().querySelector('.profile-photo img')?.getAttribute('src')).toBe('blob:elegida');
    expect(account.uploadPhoto).not.toHaveBeenCalled();
    button('Cancelar').click();
    await fixture.whenStable();
    expect(element().querySelector('.profile-photo img')).toBeNull();
    const file = await choose('otra.png');
    account.photoUrl.mockResolvedValueOnce('https://files.test/avatar');
    button('Guardar foto').click();
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(element().querySelector('.profile-photo img')?.getAttribute('src')).toBe('https://files.test/avatar');
    });
    expect(account.uploadPhoto).toHaveBeenCalledWith(file);
    expect(button('Cambiar foto')).not.toBeUndefined();
    button('Eliminar foto').click();
    await fixture.whenStable();
    expect(account.removePhoto).not.toHaveBeenCalled();
    button('Sí, eliminar').click();
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(element().querySelector('.profile-photo img')).toBeNull();
    });
    expect(account.removePhoto).toHaveBeenCalled();
    expect(button('Subir foto')).not.toBeUndefined();
  });

  it('enlaza con los pedidos y deja salir', async () => {
    await signIn([main]);
    button('Mis pedidos').click();
    expect(go).toHaveBeenCalledWith('/orders');
    button('Cerrar sesión').click();
    expect(account.signOut).toHaveBeenCalled();
  });
});
