import { ComponentFixture, TestBed } from '@angular/core/testing';
import { describe, expect, it, beforeEach } from 'vitest';
import { ComponentRef } from '@angular/core';
import { ComponentDefaultsService } from '@core/component-defaults/component-defaults';
import { SaDivider } from './sa-divider';

describe('SaDivider', () => {
  let fixture: ComponentFixture<SaDivider>;
  let component: SaDivider;
  let ref: ComponentRef<SaDivider>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [SaDivider],
    }).compileComponents();

    fixture = TestBed.createComponent(SaDivider);
    component = fixture.componentInstance;
    ref = fixture.componentRef;
    fixture.detectChanges();
  });

  it('crea el componente', () => {
    expect(component).toBeTruthy();
  });

  it('por defecto es un divisor horizontal, continuo y alineado a la izquierda', () => {
    expect(component.hostClasses()).toBe(
      'sa-divider sa-divider-horizontal sa-divider-solid sa-divider-left',
    );
  });

  it('refleja las entradas layout, type y align en las clases del host', () => {
    ref.setInput('layout', 'vertical');
    ref.setInput('type', 'dashed');
    ref.setInput('align', 'bottom');
    fixture.detectChanges();

    expect(component.hostClasses()).toBe(
      'sa-divider sa-divider-vertical sa-divider-dashed sa-divider-bottom',
    );
  });

  it('expone aria-orientation según la disposición', () => {
    ref.setInput('layout', 'vertical');
    fixture.detectChanges();

    expect(fixture.nativeElement.getAttribute('aria-orientation')).toBe('vertical');
    expect(fixture.nativeElement.getAttribute('role')).toBe('separator');
  });
});

describe('valor por defecto de SaDivider en la aplicación', () => {
  let fixture: ComponentFixture<SaDivider>;
  let component: SaDivider;
  let defaults: ComponentDefaultsService;

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [SaDivider] }).compileComponents();
    defaults = TestBed.inject(ComponentDefaultsService);
    fixture = TestBed.createComponent(SaDivider);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('es continuo, como siempre, mientras no haya valor por defecto', () => {
    expect(component.hostClasses()).toContain('sa-divider-solid');
  });

  it('toma la línea por defecto, y gana la que dice el divisor', () => {
    defaults.set({ divider: { type: 'dashed' } });
    fixture.detectChanges();
    expect(component.hostClasses()).toContain('sa-divider-dashed');
    fixture.componentRef.setInput('type', 'dotted');
    fixture.detectChanges();
    expect(component.hostClasses()).toContain('sa-divider-dotted');
    expect(component.hostClasses()).not.toContain('sa-divider-dashed');
  });
});
