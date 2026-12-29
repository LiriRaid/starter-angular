import { isSafePath, isTemporaryImage, safeImage } from './safe-image';

describe('safeImage', () => {
  it('conserva direcciones web, rutas propias, fotos temporales y muestras cortas en línea', () => {
    expect(safeImage('https://cdn.ejemplo.com/a.webp')).toBe('https://cdn.ejemplo.com/a.webp');
    expect(safeImage('/assets/logo.svg')).toBe('/assets/logo.svg');
    expect(safeImage('blob:http://localhost:4200/abc')).toBe('blob:http://localhost:4200/abc');
    expect(safeImage('data:image/svg+xml;utf8,<svg/>')).toBe('data:image/svg+xml;utf8,<svg/>');
  });

  it('descarta cualquier otra cosa, y es undefined para lo que no es texto', () => {
    expect(safeImage('javascript:alert(1)')).toBe('');
    expect(safeImage('//otro.sitio/x.png')).toBe('');
    expect(safeImage(42)).toBeUndefined();
  });

  it('distingue una foto temporal de una ruta segura', () => {
    expect(isTemporaryImage('blob:https://app.ejemplo.com/1')).toBe(true);
    expect(isTemporaryImage('https://app.ejemplo.com/1')).toBe(false);
    expect(isSafePath('/ok')).toBe(true);
    expect(isSafePath('a\\b')).toBe(false);
  });
});
