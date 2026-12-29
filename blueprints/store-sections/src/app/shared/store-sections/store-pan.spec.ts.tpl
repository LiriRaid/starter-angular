import { Component, signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { StorePan } from './store-pan';

@Component({
  selector: '__PREFIX__-pan-host',
  imports: [StorePan],
  template: '<div [appStorePan]="axis()" [preview]="preview()"><img src="data:," alt="" /></div>',
})
class Host {
  readonly axis = signal('x');
  readonly preview = signal(false);
}

describe('StorePan', () => {
  const render = async (width: number) => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const box = fixture.nativeElement.querySelector('div') as HTMLElement;
    const image = box.querySelector('img')!;
    Object.defineProperty(box, 'clientWidth', { configurable: true, value: width });
    Object.defineProperties(image, {
      offsetWidth: { configurable: true, value: 100 },
      offsetHeight: { configurable: true, value: 100 },
      naturalWidth: { configurable: true, value: 300 },
      naturalHeight: { configurable: true, value: 100 },
    });
    const pointer = (type: string, x: number): void => {
      const event = new MouseEvent(type, { bubbles: true, clientX: x, clientY: 0 });
      Object.defineProperty(event, 'pointerId', { value: 1 });
      box.dispatchEvent(event);
    };
    const drag = (): void => {
      pointer('pointerdown', 100);
      pointer('pointermove', 80);
      pointer('pointerup', 80);
    };
    return { fixture, box, image, drag };
  };

  it('mueve de lado una foto recortada en un teléfono y deja la página libre para desplazarse', async () => {
    const { box, image, drag } = await render(390);
    expect(box.style.touchAction).toBe('pan-y');
    drag();
    expect(image.style.objectPosition).toBe('60% 50%');
  });

  it('no hace nada en una pantalla ancha, en la vista previa o cuando la sección dice que no', async () => {
    const wide = await render(1280);
    wide.drag();
    expect(wide.image.style.objectPosition).toBe('');
    const preview = await render(390);
    preview.fixture.componentInstance.preview.set(true);
    await preview.fixture.whenStable();
    preview.drag();
    expect(preview.image.style.objectPosition).toBe('');
    const off = await render(390);
    off.fixture.componentInstance.axis.set('none');
    await off.fixture.whenStable();
    off.drag();
    expect(off.image.style.objectPosition).toBe('');
  });
});
