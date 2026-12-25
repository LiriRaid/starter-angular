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

  it('creates the component', () => {
    expect(component).toBeTruthy();
  });

  it('defaults to a horizontal solid divider aligned left', () => {
    expect(component.hostClasses()).toBe(
      'sa-divider sa-divider-horizontal sa-divider-solid sa-divider-left',
    );
  });

  it('reflects layout, type and align inputs in the host classes', () => {
    ref.setInput('layout', 'vertical');
    ref.setInput('type', 'dashed');
    ref.setInput('align', 'bottom');
    fixture.detectChanges();

    expect(component.hostClasses()).toBe(
      'sa-divider sa-divider-vertical sa-divider-dashed sa-divider-bottom',
    );
  });

  it('exposes aria-orientation matching the layout', () => {
    ref.setInput('layout', 'vertical');
    fixture.detectChanges();

    expect(fixture.nativeElement.getAttribute('aria-orientation')).toBe('vertical');
    expect(fixture.nativeElement.getAttribute('role')).toBe('separator');
  });
});

describe('SaDivider default of the application', () => {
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

  it('is solid, as always, while no default is set', () => {
    expect(component.hostClasses()).toContain('sa-divider-solid');
  });

  it('takes the line of the default, and the one the divider says wins', () => {
    defaults.set({ divider: { type: 'dashed' } });
    fixture.detectChanges();
    expect(component.hostClasses()).toContain('sa-divider-dashed');
    fixture.componentRef.setInput('type', 'dotted');
    fixture.detectChanges();
    expect(component.hostClasses()).toContain('sa-divider-dotted');
    expect(component.hostClasses()).not.toContain('sa-divider-dashed');
  });
});
