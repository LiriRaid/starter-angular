import { TestBed } from '@angular/core/testing';

import { CHAT_KEY } from '@shared/chat/chat-key';
import { AccountService } from './account.service';
import { InMemoryAccountService } from './in-memory-account.service';

describe('InMemoryAccountService', () => {
  const create = (): AccountService => {
    TestBed.configureTestingModule({ providers: [{ provide: AccountService, useClass: InMemoryAccountService }] });
    return TestBed.inject(AccountService);
  };
  afterEach(() => sessionStorage.clear());

  it('no sabe quién está hasta que se lee la sesión guardada', async () => {
    const account = create();
    expect(account.customer()).toBeUndefined();
    await account.start();
    expect(account.customer()).toBeNull();
  });

  it('entra con cualquier código, pide el nombre y conserva la sesión en la pestaña', async () => {
    const account = create();
    await account.start();
    await account.requestCode('ana@example.test');
    await account.verifyCode('Ana@Example.test', '123 456');
    expect(account.customer()).toMatchObject({ email: 'ana@example.test', name: '' });
    await account.saveName('Ana López');
    expect(account.customer()?.name).toBe('Ana López');
    TestBed.resetTestingModule();
    const again = create();
    await again.start();
    expect(again.customer()?.name).toBe('Ana López');
  });

  it('rechaza un correo que no lo parece, y un código vacío', async () => {
    const account = create();
    await expect(account.requestCode('ana')).rejects.toThrow('Revisa el correo');
    await expect(account.verifyCode('ana@example.test', ' ')).rejects.toThrow('El código no es correcto');
  });

  it('entra con Google de una vez, con nombre', async () => {
    const account = create();
    await account.signInWithGoogle();
    expect(account.customer()?.name).toBeTruthy();
  });

  it('cierra la sesión y olvida la conversación de este navegador', async () => {
    const account = create();
    await account.signInWithGoogle();
    localStorage.setItem(CHAT_KEY, '{"id":"c1","token":"t"}');
    await account.signOut();
    expect(account.customer()).toBeNull();
    expect(localStorage.getItem(CHAT_KEY)).toBeNull();
  });

  it('conserva una foto de perfil para la página y la quita', async () => {
    const created = vi.spyOn(URL, 'createObjectURL').mockReturnValue('blob:foto');
    const revoked = vi.spyOn(URL, 'revokeObjectURL').mockReturnValue(undefined);
    const account = create();
    await account.uploadPhoto(new File(['x'], 'yo.png', { type: 'image/png' }));
    await expect(account.photoUrl()).resolves.toBe('blob:foto');
    await account.removePhoto();
    await expect(account.photoUrl()).resolves.toBeNull();
    expect(revoked).toHaveBeenCalledWith('blob:foto');
    created.mockRestore();
    revoked.mockRestore();
  });

  it('rechaza una foto que no es una imagen', async () => {
    await expect(create().uploadPhoto(new File(['x'], 'doc.pdf', { type: 'application/pdf' }))).rejects.toThrow('JPG, PNG o WebP');
  });
});
