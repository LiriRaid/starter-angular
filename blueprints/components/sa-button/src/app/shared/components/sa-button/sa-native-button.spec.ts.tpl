import { ChangeDetectionStrategy, Component } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { SaNativeButton } from './sa-native-button';

@Component({
  imports: [SaNativeButton],
  template: '<form><button sa-button class="chip">Uno</button><button sa-button type="submit">Enviar</button></form>',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
class Host {}

describe('SaNativeButton', () => {
  it('keeps the button and its classes, and only types the ones without a type', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const [chip, send] = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('button'));
    expect(chip!.className).toBe('chip');
    expect(chip!.getAttribute('type')).toBe('button');
    expect(send!.getAttribute('type')).toBe('submit');
  });
});
