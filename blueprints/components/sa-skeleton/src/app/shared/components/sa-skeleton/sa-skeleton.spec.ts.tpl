import { ComponentFixture, TestBed } from '@angular/core/testing';
import { describe, expect, it, beforeEach } from 'vitest';
import { ComponentRef } from '@angular/core';
import { SaSkeleton } from './sa-skeleton';

type SaSkeletonInternals = {
  resolvedRadius: () => string;
  lineClass: () => string;
  fillWidth: () => string;
  fillHeight: () => string;
};

describe('SaSkeleton', () => {
  let fixture: ComponentFixture<SaSkeleton>;
  let component: SaSkeleton;
  let internals: SaSkeletonInternals;
  let ref: ComponentRef<SaSkeleton>;

  beforeEach(async () => {
    TestBed.overrideComponent(SaSkeleton, { set: { imports: [], template: '' } });

    await TestBed.configureTestingModule({
      imports: [SaSkeleton],
    }).compileComponents();

    fixture = TestBed.createComponent(SaSkeleton);
    component = fixture.componentInstance;
    internals = component as unknown as SaSkeletonInternals;
    ref = fixture.componentRef;
    fixture.detectChanges();
  });

  it('crea el componente', () => {
    expect(component).toBeTruthy();
  });

  it('resolvedRadius devuelve la entrada radius en los rectángulos', () => {
    ref.setInput('radius', '1rem');
    fixture.detectChanges();
    expect(internals.resolvedRadius()).toBe('1rem');
  });

  it('resolvedRadius devuelve 50% cuando la forma es circle', () => {
    ref.setInput('shape', 'circle');
    fixture.detectChanges();
    expect(internals.resolvedRadius()).toBe('50%');
  });

  it('lineClass combina la clase base con la entrada textClass', () => {
    ref.setInput('textClass', 'text-body-2');
    fixture.detectChanges();
    expect(internals.lineClass()).toContain('text-body-2');
    expect(internals.lineClass()).toContain('sa-skeleton-line');
  });

  it('fillWidth devuelve 100% cuando fill es true', () => {
    ref.setInput('fill', true);
    fixture.detectChanges();
    expect(internals.fillWidth()).toBe('100%');
  });

  it('fillWidth devuelve la entrada width cuando fill es false', () => {
    ref.setInput('fill', false);
    ref.setInput('width', '200px');
    fixture.detectChanges();
    expect(internals.fillWidth()).toBe('200px');
  });

  it('fillHeight devuelve 100% cuando fill es true', () => {
    ref.setInput('fill', true);
    fixture.detectChanges();
    expect(internals.fillHeight()).toBe('100%');
  });
});
