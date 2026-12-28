import { TestBed } from '@angular/core/testing';

import { SaInput } from './sa-input';

describe('SaInput, a number that says nothing yet', () => {
  const focus = async (value: string, type = 'number'): Promise<HTMLInputElement> => {
    const fixture = TestBed.createComponent(SaInput);
    fixture.componentRef.setInput('inputId', 'price');
    fixture.componentRef.setInput('type', type);
    fixture.componentRef.setInput('value', value);
    await fixture.whenStable();
    const input = (fixture.nativeElement as HTMLElement).querySelector('input')!;
    input.dispatchEvent(new FocusEvent('focus'));
    return input;
  };
  const selected = (input: HTMLInputElement) => input.value.slice(input.selectionStart ?? 0, input.selectionEnd ?? 0);

  it('selects a zero on entering, so what is typed takes its place, and the click does not undo it', async () => {
    const input = await focus('0');
    expect(selected(input)).toBe('0');
    const up = new MouseEvent('mouseup', { cancelable: true });
    input.dispatchEvent(up);
    expect(up.defaultPrevented).toBe(true);
    const again = new MouseEvent('mouseup', { cancelable: true });
    input.dispatchEvent(again);
    expect(again.defaultPrevented).toBe(false);
  });

  it('leaves any other number, and a text, as they are', async () => {
    expect(selected(await focus('250'))).toBe('');
    TestBed.resetTestingModule();
    expect(selected(await focus('0', 'text'))).toBe('');
  });
});
