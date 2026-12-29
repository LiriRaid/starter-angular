import { TestBed } from '@angular/core/testing';
import { DOCUMENT } from '@angular/common';
import { describe, expect, it, vi, beforeEach, afterEach } from 'vitest';
import { contrastRatio, sanitizePalette } from './theme-palette';
import { ThemeService } from './theme.service';

describe('ThemeService', () => {
  let service: ThemeService;
  let document: Document;

  beforeEach(() => {
    vi.spyOn(window, 'requestAnimationFrame').mockImplementation((cb) => {
      cb(0);
      return 0;
    });
    localStorage.clear();

    TestBed.configureTestingModule({});
    service = TestBed.inject(ThemeService);
    document = TestBed.inject(DOCUMENT);
  });

  afterEach(() => {
    vi.restoreAllMocks();
    localStorage.clear();
    document.documentElement.classList.remove('dark');
  });

  it('crea el servicio', () => {
    expect(service).toBeTruthy();
  });

  it('arranca con oscuro como señal de modo por defecto', () => {
    expect(service.mode()).toBe('dark');
  });

  it('toggleMode cambia de oscuro a claro', () => {
    service.mode['set']('dark');
    service.toggleMode();
    expect(service.mode()).toBe('light');
  });

  it('toggleMode cambia de claro a oscuro', () => {
    service.setMode('light');
    service.toggleMode();
    expect(service.mode()).toBe('dark');
  });

  it('setMode actualiza la señal del modo y la guarda en localStorage', () => {
    service.setMode('light');
    expect(service.mode()).toBe('light');
    expect(localStorage.getItem('__PROJECT_NAME__:theme-mode')).toBe('light');
  });

  it('setMode dark añade la clase dark a documentElement', () => {
    service.setMode('dark');
    expect(document.documentElement.classList.contains('dark')).toBe(true);
  });

  it('setMode light quita la clase dark de documentElement', () => {
    document.documentElement.classList.add('dark');
    service.setMode('light');
    expect(document.documentElement.classList.contains('dark')).toBe(false);
  });

  describe('la paleta', () => {
    const gold = { key: 'dorado', label: 'Dorado', hex: '#d4b072' };
    const property = (name: string): string =>
      document.documentElement.style.getPropertyValue(name);

    it('ofrece los colores activos y aplica uno añadido, con un texto que se lee sobre él', () => {
      service.setPalette(sanitizePalette({ primary: { disabled: ['angular'], custom: [gold] } }));
      expect(service.primaryColors().map((color) => color.key)).not.toContain('angular');
      service.applyColor('dorado');
      expect(property('--sa-primary-color')).toBe('#d4b072');
      service.setMode('light');
      expect(property('--sa-primary-contrast-color')).toBe('#171717');
      service.applyColor('blue');
      expect(property('--sa-primary-contrast-color')).toBe('#ffffff');
    });

    it('pinta un color añadido oscuro para que se vea en oscuro, y tal cual en claro', () => {
      service.setPalette(
        sanitizePalette({
          primary: { custom: [{ key: 'negro', label: 'Negro', hex: '#141414' }] },
        }),
      );
      service.applyColor('negro');
      service.setMode('dark');
      expect(contrastRatio(property('--sa-primary-color'), '#171717')).toBeGreaterThanOrEqual(3);
      expect(property('--sa-primary-500')).toBe(property('--sa-primary-color'));
      service.setMode('light');
      expect(property('--sa-primary-color')).toBe('#141414');
    });

    it('deja el color elegido cuando se apaga, y lo devuelve cuando se activa otra vez', () => {
      service.applyColor('blue');
      service.setPalette(sanitizePalette({ primary: { disabled: ['blue'] } }));
      expect(service.primaryColorKey()).toBe('black');
      expect(localStorage.getItem('__PROJECT_NAME__:primary-color')).toBe('blue');
      service.setPalette(sanitizePalette(undefined));
      expect(service.primaryColorKey()).toBe('blue');
    });

    it('encuentra un color añadido que el usuario había elegido cuando llega la paleta de la plataforma', () => {
      localStorage.setItem('__PROJECT_NAME__:primary-color', 'dorado');
      service.initialize();
      expect(service.primaryColorKey()).toBe('black');
      service.setPalette(sanitizePalette({ primary: { custom: [gold] } }));
      expect(service.primaryColorKey()).toBe('dorado');
    });
  });

  it('initialize lee de localStorage el modo guardado', () => {
    localStorage.setItem('__PROJECT_NAME__:theme-mode', 'light');
    service.initialize();
    expect(service.mode()).toBe('light');
  });
});
