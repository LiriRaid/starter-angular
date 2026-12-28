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

  it('pide el correo y la contraseña', async () => {
    await expect(new InMemorySessionSource().signIn({ email: '', password: '', remember: false })).rejects.toThrow('Escribe tu correo y tu contraseña.');
  });

  it('cierra la sesión', async () => {
    const source = new InMemorySessionSource();
    await source.signInWithGoogle();
    await source.signOut();
    expect((await source.current()).state).toBeNull();
  });
});
