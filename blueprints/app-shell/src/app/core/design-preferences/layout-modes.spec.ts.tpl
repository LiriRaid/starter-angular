import {
  DEFAULT_LAYOUT_MODE,
  ENABLED_LAYOUT_MODES,
  LAYOUT_MODES,
  layoutTraits,
} from './layout-modes';

describe('modos de disposición', () => {
  it('lista los seis modos de la página de diseño', () => {
    expect(LAYOUT_MODES.map((mode) => mode.id)).toEqual([
      'wide-joined',
      'compact-joined',
      'floating-wide',
      'floating-compact',
      'transparent-joined',
      'transparent-floating',
    ]);
  });

  it('describe cada modo con los tres rasgos de la demostración', () => {
    const traitsOf = (id: string) => LAYOUT_MODES.find((mode) => mode.id === id);
    expect(traitsOf('wide-joined')).toMatchObject({
      compact: false,
      floating: false,
      transparent: false,
    });
    expect(traitsOf('compact-joined')).toMatchObject({
      compact: true,
      floating: false,
      transparent: false,
    });
    expect(traitsOf('floating-wide')).toMatchObject({
      compact: false,
      floating: true,
      transparent: false,
    });
    expect(traitsOf('floating-compact')).toMatchObject({
      compact: true,
      floating: true,
      transparent: false,
    });
    expect(traitsOf('transparent-joined')).toMatchObject({
      compact: false,
      floating: false,
      transparent: true,
    });
    expect(traitsOf('transparent-floating')).toMatchObject({
      compact: false,
      floating: true,
      transparent: true,
    });
  });

  it('entrega los rasgos de un modo con los nombres que leen las hojas de estilo', () => {
    expect(layoutTraits('floating-wide')).toEqual({
      compact: false,
      floating: true,
      transparent: false,
    });
    expect(layoutTraits('floating-compact')).toEqual({
      compact: true,
      floating: true,
      transparent: false,
    });
  });

  it('tiene un modo por defecto construido y habilitado', () => {
    expect(DEFAULT_LAYOUT_MODE).toBe('floating-wide');
    expect(ENABLED_LAYOUT_MODES).toContain(DEFAULT_LAYOUT_MODE);
    expect(LAYOUT_MODES.find((mode) => mode.id === DEFAULT_LAYOUT_MODE)?.built).toBe(true);
  });

  it('habilita solo modos construidos del catálogo, sin repetir ninguno', () => {
    for (const id of ENABLED_LAYOUT_MODES) {
      expect(LAYOUT_MODES.find((mode) => mode.id === id)?.built, id).toBe(true);
    }
    expect(new Set(ENABLED_LAYOUT_MODES).size).toBe(ENABLED_LAYOUT_MODES.length);
  });
});
