import { Component } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { SaChip, STATE_COLORS } from './sa-chip';

@Component({ imports: [SaChip], template: '<sa-chip [color]="colors.active" icon="CircleCheck">Activo</sa-chip><sa-chip color="#8b5cf6">3 permisos</sa-chip>' })
class Host {
  protected readonly colors = STATE_COLORS;
}

describe('SaChip', () => {
  it('encloses its text with the colour given, and its icon when there is one', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const [state, plain] = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll<HTMLElement>('sa-chip'));
    expect(state!.textContent!.trim()).toBe('Activo');
    expect(state!.style.getPropertyValue('--sa-chip-color')).toBe('var(--app-status-online)');
    expect(state!.querySelector('sa-icon')).not.toBeNull();
    expect(plain!.style.getPropertyValue('--sa-chip-color')).toBe('#8b5cf6');
    expect(plain!.querySelector('sa-icon')).toBeNull();
  });
});
