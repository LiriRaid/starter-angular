import { ComponentFixture, TestBed } from '@angular/core/testing';
import { describe, expect, it, vi, beforeEach } from 'vitest';
import { ComponentRef } from '@angular/core';
import { SaToggle } from './sa-toggle';

type ToggleInternals = { localChecked: () => boolean };

describe('SaToggle', () => {
  let fixture: ComponentFixture<SaToggle>;
  let component: SaToggle;
  let ref: ComponentRef<SaToggle>;

  beforeEach(async () => {
    TestBed.overrideComponent(SaToggle, { set: { imports: [], template: '' } });

    await TestBed.configureTestingModule({
      imports: [SaToggle],
    }).compileComponents();

    fixture = TestBed.createComponent(SaToggle);
    component = fixture.componentInstance;
    ref = fixture.componentRef;
    fixture.detectChanges();
  });

  it('crea el componente', () => {
    expect(component).toBeTruthy();
  });

  it('localChecked refleja la entrada checked', () => {
    ref.setInput('checked', true);
    fixture.detectChanges();
    expect((component as unknown as ToggleInternals).localChecked()).toBe(true);
  });

  it('onToggle invierte localChecked', () => {
    component.onToggle();
    expect((component as unknown as ToggleInternals).localChecked()).toBe(true);
    component.onToggle();
    expect((component as unknown as ToggleInternals).localChecked()).toBe(false);
  });

  it('onToggle emite la salida changed con el valor nuevo', () => {
    const spy = vi.spyOn(component.changed, 'emit');
    ref.setInput('checked', true);
    fixture.detectChanges();
    component.onToggle();
    expect(spy).toHaveBeenCalledWith(false);
  });
});
