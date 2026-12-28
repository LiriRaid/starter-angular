import { ComponentFixture, TestBed } from '@angular/core/testing';
import { describe, expect, it, beforeEach } from 'vitest';
import { ComponentDefaultsService } from '@core/component-defaults/component-defaults';
import { SaAvatar } from './sa-avatar';
import { ComponentRef } from '@angular/core';

type SaAvatarInternals = {
  radius: () => string;
  initialsClass: () => string;
  initialsFontSize: () => string | null;
  resolvedDotSize: () => string;
  resolvedDotIconSize: () => number;
  dotIcon: () => string | null;
};

describe('SaAvatar', () => {
  let fixture: ComponentFixture<SaAvatar>;
  let component: SaAvatar;
  let internals: SaAvatarInternals;
  let ref: ComponentRef<SaAvatar>;

  beforeEach(async () => {
    TestBed.overrideComponent(SaAvatar, { set: { imports: [], template: '' } });

    await TestBed.configureTestingModule({
      imports: [SaAvatar],
    }).compileComponents();

    fixture = TestBed.createComponent(SaAvatar);
    component = fixture.componentInstance;
    internals = component as unknown as SaAvatarInternals;
    ref = fixture.componentRef;
    fixture.detectChanges();
  });

  it('el radio es 9999px en la forma circular', () => {
    ref.setInput('shape', 'circle');
    fixture.detectChanges();
    expect(internals.radius()).toBe('9999px');
  });

  it('el radio es proporcional al tamaño en la forma redondeada', () => {
    ref.setInput('shape', 'rounded');
    ref.setInput('size', 40);
    fixture.detectChanges();
    expect(internals.radius()).toBe(`${Math.round(40 * 0.28)}px`);
  });

  it('initialsClass incluye la entrada textClass', () => {
    ref.setInput('textClass', 'text-caption-1-bold');
    fixture.detectChanges();
    expect(internals.initialsClass()).toContain('text-caption-1-bold');
  });

  describe('el tamaño de las iniciales', () => {
    const classAt = (size: number): string => {
      ref.setInput('size', size);
      fixture.detectChanges();
      return internals.initialsClass();
    };
    /** El tamaño de letra, en px, que representa la clase de Tailwind de las iniciales. */
    const pixelsOf = (classes: string): number => {
      const sizes: Record<string, number> = {
        'text-xs': 12,
        'text-sm': 14,
        'text-base': 16,
        'text-lg': 18,
        'text-xl': 20,
        'text-2xl': 24,
        'text-3xl': 30,
        'text-4xl': 36,
        'text-5xl': 48,
      };
      const arbitrary = /text-\[(\d+)px\]/.exec(classes);
      if (arbitrary) return Number(arbitrary[1]);
      const named = classes.split(' ').find((token) => token in sizes);
      if (!named) throw new Error(`no hay clase de tamaño en "${classes}"`);
      return sizes[named];
    };

    it('crece con el avatar: cuanto mayor el círculo, mayores las letras', () => {
      const sizes = [20, 24, 28, 32, 40, 48, 56, 64, 80, 96, 128];
      const pixels = sizes.map((size) => pixelsOf(classAt(size)));
      for (let index = 1; index < pixels.length; index += 1) {
        expect(pixels[index], `${sizes[index]}px`).toBeGreaterThanOrEqual(pixels[index - 1]);
      }
      expect(pixels[0]).toBeLessThan(pixels[pixels.length - 1]);
    });

    it('mantiene las letras en torno a un tercio del avatar, del más pequeño al más grande', () => {
      for (const size of [24, 32, 40, 56, 80, 96]) {
        const ratio = pixelsOf(classAt(size)) / size;
        expect(ratio, `${size}px`).toBeGreaterThan(0.3);
        expect(ratio, `${size}px`).toBeLessThan(0.45);
      }
    });

    it('usa un tamaño arbitrario cuando el avatar es demasiado pequeño para cualquier tamaño con nombre de Tailwind', () => {
      expect(classAt(24)).toContain('text-[9px]');
      expect(classAt(20)).toContain('text-[8px]');
    });

    it('usa los tamaños con nombre de Tailwind en los avatares habituales', () => {
      expect(classAt(32)).toContain('text-xs');
      expect(classAt(40)).toContain('text-sm');
      expect(classAt(56)).toContain('text-xl');
    });

    it('ya no lleva un tamaño de texto fijo', () => {
      expect(classAt(24)).not.toContain('text-caption');
      expect(classAt(56)).not.toContain('text-caption');
    });

    it('respeta un tamaño de texto que da quien lo usa, y conserva el resto de sus clases', () => {
      ref.setInput('size', 56);
      ref.setInput('textClass', 'text-caption-2-bold tracking-wide');
      fixture.detectChanges();
      expect(internals.initialsClass()).toContain('text-caption-2-bold');
      expect(internals.initialsClass()).toContain('tracking-wide');
      expect(internals.initialsClass()).not.toContain('text-xl');
    });

    it('conserva el tamaño proporcional cuando quien lo usa solo añade un peso o un espaciado', () => {
      ref.setInput('size', 40);
      ref.setInput('textClass', 'tracking-wide');
      fixture.detectChanges();
      expect(internals.initialsClass()).toContain('tracking-wide');
      expect(internals.initialsClass()).toContain('text-sm');
    });

    it('escala a partir del mismo tamaño el que viene dado en CSS', () => {
      ref.setInput('cssSize', '3.5rem');
      fixture.detectChanges();
      expect(internals.initialsFontSize()).toBe('calc(3.5rem * 0.38)');
      expect(internals.initialsClass()).not.toMatch(/text-(xs|sm|base|lg|\d?xl|\[)/);
    });

    it('no toma un tamaño en línea cuando el avatar se mide en píxeles, así decide la clase', () => {
      ref.setInput('size', 40);
      fixture.detectChanges();
      expect(internals.initialsFontSize()).toBeNull();
    });
  });

  it('resolvedDotSize/resolvedDotIconSize usan el grupo pequeño con size <= 40', () => {
    ref.setInput('size', 40);
    fixture.detectChanges();
    expect(internals.resolvedDotSize()).toBe('0.875rem');
    expect(internals.resolvedDotIconSize()).toBe(10);
  });

  it('resolvedDotSize/resolvedDotIconSize usan el grupo grande con size > 40', () => {
    ref.setInput('size', 42);
    fixture.detectChanges();
    expect(internals.resolvedDotSize()).toBe('1rem');
    expect(internals.resolvedDotIconSize()).toBe(12);
  });

  it('las entradas dotSize/dotIconSize anulan el grupo calculado', () => {
    ref.setInput('size', 40);
    ref.setInput('dotSize', '1.75rem');
    ref.setInput('dotIconSize', 20);
    fixture.detectChanges();
    expect(internals.resolvedDotSize()).toBe('1.75rem');
    expect(internals.resolvedDotIconSize()).toBe(20);
  });

  it('dotIcon resuelve el icono del estado, null en línea', () => {
    ref.setInput('presenceStatus', 'busy');
    fixture.detectChanges();
    expect(internals.dotIcon()).toBe('CircleMinus');

    ref.setInput('presenceStatus', 'online');
    fixture.detectChanges();
    expect(internals.dotIcon()).toBeNull();
  });
});

describe('valor por defecto de SaAvatar en la aplicación', () => {
  let fixture: ComponentFixture<SaAvatar>;
  let component: SaAvatar;
  let defaults: ComponentDefaultsService;

  beforeEach(async () => {
    TestBed.overrideComponent(SaAvatar, { set: { imports: [], template: '' } });
    await TestBed.configureTestingModule({ imports: [SaAvatar] }).compileComponents();
    defaults = TestBed.inject(ComponentDefaultsService);
    fixture = TestBed.createComponent(SaAvatar);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('es un círculo, como siempre, mientras no haya valor por defecto', () => {
    expect(component.resolvedShape()).toBe('circle');
  });

  it('toma la forma por defecto, y gana la que dice el avatar', () => {
    defaults.set({ avatar: { shape: 'rounded' } });
    expect(component.resolvedShape()).toBe('rounded');
    fixture.componentRef.setInput('shape', 'circle');
    fixture.detectChanges();
    expect(component.resolvedShape()).toBe('circle');
  });
});
