import { AVATAR_ACCENTS, accentFor } from './avatar-accent';

describe('accentFor', () => {
  it('devuelve uno de los colores de la paleta', () => {
    expect(AVATAR_ACCENTS).toContain(accentFor('Ada Lovelace') as (typeof AVATAR_ACCENTS)[number]);
  });

  it('da a la misma semilla el mismo color siempre', () => {
    expect(accentFor('user-42')).toBe(accentFor('user-42'));
  });

  it('admite una semilla vacía', () => {
    expect(AVATAR_ACCENTS).toContain(accentFor('') as (typeof AVATAR_ACCENTS)[number]);
  });
});
