import { TestBed } from '@angular/core/testing';

import { SaInput } from './sa-input';

describe('SaInput · teléfono con país por defecto', () => {
  it('escribe el código del país aunque el campo empiece vacío, y agrupa como allí se lee', async () => {
    await TestBed.configureTestingModule({ imports: [SaInput] }).compileComponents();
    const fixture = TestBed.createComponent(SaInput);
    fixture.componentRef.setInput('type', 'tel');
    fixture.componentRef.setInput('phoneCountryPicker', true);
    fixture.componentRef.setInput('defaultCountryIso2', 'hn');
    fixture.componentRef.setInput('value', '');
    const sent: string[] = [];
    fixture.componentInstance.valueChange.subscribe((value) => sent.push(value as string));
    await fixture.whenStable();
    const field = fixture.nativeElement.querySelector('input[type="tel"]') as HTMLInputElement;

    field.value = '99990000';
    field.dispatchEvent(new Event('input'));
    await fixture.whenStable();

    expect(sent.at(-1)).toBe('+504 9999 0000');
    expect(field.value).toBe('9999 0000');
  });
});
