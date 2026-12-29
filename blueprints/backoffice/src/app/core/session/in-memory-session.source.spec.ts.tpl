import { InMemorySessionSource } from './in-memory-session.source';

describe('InMemorySessionSource', () => {
  beforeEach(() => sessionStorage.clear());

  it('entra con cualquier correo y contraseña, y una recarga conserva la sesión de ejemplo', async () => {
    const source = new InMemorySessionSource();
    expect((await source.current()).state).toBeNull();
    const answer = await source.signIn({ email: ' ana@ejemplo.com ', password: 'secreta', remember: true });
    expect(answer.state?.user.email).toBe('ana@ejemplo.com');
    expect((await new InMemorySessionSource().current()).state?.permissions).toContain('users.manage');
  });

  it('da el permiso de productos, y ninguno de un diseño de tienda que este panel no tiene', async () => {
    const source = new InMemorySessionSource();
    await source.signInWithGoogle();
    const permissions = (await source.current()).state!.permissions;
    expect(permissions).toContain('products.write');
    expect(permissions.filter((code) => code.startsWith('storefront.'))).toEqual([]);
  });

  it('pide el correo y la contraseña', async () => {
    await expect(new InMemorySessionSource().signIn({ email: '', password: '', remember: false })).rejects.toThrow('Escribe tu correo y tu contraseña.');
  });

  it('calcula las pistas del skeleton solo cuando se piden, y sin ellas la sesión abre igual', async () => {
    const source = new InMemorySessionSource();
    const hints = vi.fn(async () => ({ orders: { rows: 1 } }));
    source.hints = hints;
    await source.signInWithGoogle();
    hints.mockClear();
    expect((await source.current(false)).state?.skeletonHints).toBeUndefined();
    expect(hints).not.toHaveBeenCalled();
    expect((await source.current(true)).state?.skeletonHints).toEqual({ orders: { rows: 1 } });
    hints.mockRejectedValueOnce(new Error('x'));
    expect((await source.current(true)).state).not.toBeNull();
  });

  it('cierra la sesión', async () => {
    const source = new InMemorySessionSource();
    await source.signInWithGoogle();
    await source.signOut();
    expect((await source.current()).state).toBeNull();
  });
});
