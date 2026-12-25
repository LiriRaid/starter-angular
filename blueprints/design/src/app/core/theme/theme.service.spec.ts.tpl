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

  it('creates the service', () => {
    expect(service).toBeTruthy();
  });

  it('initializes with dark as default mode signal', () => {
    expect(service.mode()).toBe('dark');
  });

  it('toggleMode switches from dark to light', () => {
    service.mode['set']('dark');
    service.toggleMode();
    expect(service.mode()).toBe('light');
  });

  it('toggleMode switches from light to dark', () => {
    service.setMode('light');
    service.toggleMode();
    expect(service.mode()).toBe('dark');
  });

  it('setMode updates the mode signal and persists to localStorage', () => {
    service.setMode('light');
    expect(service.mode()).toBe('light');
    expect(localStorage.getItem('__PROJECT_NAME__:theme-mode')).toBe('light');
  });

  it('setMode dark adds the dark class to documentElement', () => {
    service.setMode('dark');
    expect(document.documentElement.classList.contains('dark')).toBe(true);
  });

  it('setMode light removes the dark class from documentElement', () => {
    document.documentElement.classList.add('dark');
    service.setMode('light');
    expect(document.documentElement.classList.contains('dark')).toBe(false);
  });

  describe('the palette', () => {
    const gold = { key: 'dorado', label: 'Dorado', hex: '#d4b072' };
    const property = (name: string): string =>
      document.documentElement.style.getPropertyValue(name);

    it('offers the colours that are on and applies an added one, with a text that is read on it', () => {
      service.setPalette(sanitizePalette({ primary: { disabled: ['angular'], custom: [gold] } }));
      expect(service.primaryColors().map((color) => color.key)).not.toContain('angular');
      service.applyColor('dorado');
      expect(property('--sa-primary-color')).toBe('#d4b072');
      service.setMode('light');
      expect(property('--sa-primary-contrast-color')).toBe('#171717');
      service.applyColor('blue');
      expect(property('--sa-primary-contrast-color')).toBe('#ffffff');
    });

    it('paints a dark added colour so it is seen in dark, and as it is in light', () => {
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

    it('leaves the chosen colour when it is turned off, and gives it back when it is on again', () => {
      service.applyColor('blue');
      service.setPalette(sanitizePalette({ primary: { disabled: ['blue'] } }));
      expect(service.primaryColorKey()).toBe('black');
      expect(localStorage.getItem('__PROJECT_NAME__:primary-color')).toBe('blue');
      service.setPalette(sanitizePalette(undefined));
      expect(service.primaryColorKey()).toBe('blue');
    });

    it('finds an added colour the user had chosen once the palette of the platform arrives', () => {
      localStorage.setItem('__PROJECT_NAME__:primary-color', 'dorado');
      service.initialize();
      expect(service.primaryColorKey()).toBe('black');
      service.setPalette(sanitizePalette({ primary: { custom: [gold] } }));
      expect(service.primaryColorKey()).toBe('dorado');
    });
  });

  it('initialize reads stored mode from localStorage', () => {
    localStorage.setItem('__PROJECT_NAME__:theme-mode', 'light');
    service.initialize();
    expect(service.mode()).toBe('light');
  });
});
