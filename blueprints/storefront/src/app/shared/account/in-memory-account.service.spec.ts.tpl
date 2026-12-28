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

  it('does not know who is there until the stored session is read', async () => {
    const account = create();
    expect(account.customer()).toBeUndefined();
    await account.start();
    expect(account.customer()).toBeNull();
  });

  it('enters with any code, asks for the name, and keeps the session for the tab', async () => {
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

  it('refuses an email that does not look like one, and an empty code', async () => {
    const account = create();
    await expect(account.requestCode('ana')).rejects.toThrow('Revisa el correo');
    await expect(account.verifyCode('ana@example.test', ' ')).rejects.toThrow('El código no es correcto');
  });

  it('enters with Google at once, with a name', async () => {
    const account = create();
    await account.signInWithGoogle();
    expect(account.customer()?.name).toBeTruthy();
  });

  it('closes the session and forgets the conversation of this browser', async () => {
    const account = create();
    await account.signInWithGoogle();
    localStorage.setItem(CHAT_KEY, '{"id":"c1","token":"t"}');
    await account.signOut();
    expect(account.customer()).toBeNull();
    expect(localStorage.getItem(CHAT_KEY)).toBeNull();
  });

  it('keeps a profile photo for the page and removes it', async () => {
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

  it('refuses a photo that is not an image', async () => {
    await expect(create().uploadPhoto(new File(['x'], 'doc.pdf', { type: 'application/pdf' }))).rejects.toThrow('JPG, PNG o WebP');
  });
});
