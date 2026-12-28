import { Component } from '@angular/core';
import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { SaCarousel } from './sa-carousel';
import { SaCarouselItem } from './sa-carousel-item';

const IMAGES = ['/a.webp', '/b.webp', '/c.webp'];

@Component({
  imports: [SaCarousel, SaCarouselItem],
  template: `
    <sa-carousel mode="card" [autoPlay]="false">
      @for (card of cards; track card) {
        <article saCarouselItem [attr.data-carousel-key]="card">
          <h3 data-carousel-title>{{ card }}</h3>
        </article>
      }
    </sa-carousel>
  `,
})
class CardHost {
  readonly cards = ['Uno', 'Dos', 'Tres'];
}

describe('SaCarousel', () => {
  describe('screenshot mode (by default)', () => {
    let fixture: ComponentFixture<SaCarousel>;
    const element = (): HTMLElement => fixture.nativeElement as HTMLElement;

    const render = async (images: string[]): Promise<void> => {
      fixture = TestBed.createComponent(SaCarousel);
      fixture.componentRef.setInput('images', images);
      fixture.componentRef.setInput('autoPlay', false);
      await fixture.whenStable();
    };

    it('starts with autoplay of 4 seconds and no images', () => {
      fixture = TestBed.createComponent(SaCarousel);
      const carousel = fixture.componentInstance;
      expect(carousel.mode()).toBe('screenshot');
      expect(carousel.images()).toEqual([]);
      expect(carousel.autoPlay()).toBe(true);
      expect(carousel.autoPlayDuration()).toBe(4000);
    });

    it('says so when it has no images', async () => {
      await render([]);
      expect(element().textContent).toContain('Sin imágenes');
      expect(element().querySelector('.carousel-slide')).toBeNull();
    });

    it('draws one slide per image, with a bar per image and the counter', async () => {
      await render(IMAGES);
      expect(element().querySelectorAll('.carousel-slide')).toHaveLength(3);
      expect(
        Array.from(element().querySelectorAll('.carousel-img')).map((image) =>
          image.getAttribute('src'),
        ),
      ).toEqual(IMAGES);
      expect(element().querySelectorAll('.slide-nav-item')).toHaveLength(3);
      expect(element().querySelector('.carousel-counter')?.textContent?.trim()).toBe('1 / 3');
      expect(element().querySelector('.slide-nav-item')?.getAttribute('aria-current')).toBe('true');
    });

    it('marks the slides as placed once the script positions them, so before that only the first shows', async () => {
      await render(IMAGES);
      const slides = element().querySelector('.carousel-slides');
      expect(slides?.classList.contains('is-placed')).toBe(true);
      expect(element().querySelectorAll('.carousel-slide')).toHaveLength(3);
    });

    it('goes to an image from its bar and offers the full screen view', async () => {
      await render(IMAGES);
      (
        element().querySelectorAll<HTMLButtonElement>('.slide-nav-item')[2] as HTMLButtonElement
      ).click();
      await fixture.whenStable();
      expect(element().querySelector('.carousel-counter')?.textContent?.trim()).toBe('3 / 3');
      expect(element().querySelector('.expand-btn')?.getAttribute('aria-label')).toBe(
        'Ver en pantalla completa',
      );
    });

    it('has no bars nor counter with a single image', async () => {
      await render(['/a.webp']);
      expect(element().querySelector('.slide-nav')).toBeNull();
      expect(element().querySelector('.carousel-counter')).toBeNull();
    });

    it('moves a wide or zoomed image left and right too', async () => {
      await render(['/wide.webp']);
      fixture.componentRef.setInput('framingEnabled', true);
      await fixture.whenStable();
      const slide = element().querySelector<HTMLElement>('.carousel-slide')!;
      const image = slide.querySelector('img')!;
      Object.defineProperties(image, { naturalWidth: { configurable: true, value: 200 }, naturalHeight: { configurable: true, value: 100 } });
      vi.spyOn(image, 'getBoundingClientRect').mockReturnValue({ width: 100, height: 100 } as DOMRect);
      const changes: { index: number; x: number; y: number }[] = [];
      fixture.componentInstance.imageFocusChange.subscribe((change) => changes.push(change));
      slide.setPointerCapture = vi.fn();
      const pointer = (type: string, x: number): void => {
        const event = new MouseEvent(type, { bubbles: true, button: 0, clientX: x, clientY: 10 });
        Object.defineProperties(event, { pointerId: { value: 1 }, pointerType: { value: 'mouse' } });
        slide.dispatchEvent(event);
      };
      pointer('pointerdown', 40);
      pointer('pointermove', 20);
      pointer('pointerup', 20);
      expect(changes.at(-1)).toEqual({ index: 0, x: 70, y: 50 });
    });

    it('leaves a sideways drag to the slides when only a few pixels of the image are left out', async () => {
      await render(['/almost.webp']);
      fixture.componentRef.setInput('framingEnabled', true);
      await fixture.whenStable();
      const slide = element().querySelector<HTMLElement>('.carousel-slide')!;
      const image = slide.querySelector('img')!;
      Object.defineProperties(image, { naturalWidth: { configurable: true, value: 102 }, naturalHeight: { configurable: true, value: 100 } });
      vi.spyOn(image, 'getBoundingClientRect').mockReturnValue({ width: 100, height: 100 } as DOMRect);
      const changes: unknown[] = [];
      fixture.componentInstance.imageFocusChange.subscribe((change) => changes.push(change));
      slide.setPointerCapture = vi.fn();
      for (const [type, x] of [['pointerdown', 60], ['pointermove', 20], ['pointerup', 20]] as const) {
        const event = new MouseEvent(type, { bubbles: true, button: 0, clientX: x, clientY: 10 });
        Object.defineProperties(event, { pointerId: { value: 1 }, pointerType: { value: 'mouse' } });
        slide.dispatchEvent(event);
      }
      expect(changes).toEqual([]);
    });

    it('adjusts vertical focus only when the image overflows vertically in preview', async () => {
      await render(['/tall.webp']);
      fixture.componentRef.setInput('framingEnabled', true);
      await fixture.whenStable();
      const slide = element().querySelector<HTMLElement>('.carousel-slide')!;
      const image = slide.querySelector('img')!;
      Object.defineProperties(image, {
        naturalWidth: { configurable: true, value: 100 },
        naturalHeight: { configurable: true, value: 200 },
      });
      vi.spyOn(image, 'getBoundingClientRect').mockReturnValue({
        width: 100,
        height: 100,
      } as DOMRect);
      const changes: { index: number; x: number; y: number }[] = [];
      fixture.componentInstance.imageFocusChange.subscribe((change) => changes.push(change));
      slide.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true }));
      expect(changes).toEqual([{ index: 0, x: 50, y: 51 }]);
      slide.setPointerCapture = vi.fn();
      const pointer = (type: string, y: number): void => {
        const event = new MouseEvent(type, { bubbles: true, button: 0, clientX: 10, clientY: y });
        Object.defineProperties(event, {
          pointerId: { value: 1 },
          pointerType: { value: 'mouse' },
        });
        slide.dispatchEvent(event);
      };
      pointer('pointerdown', 10);
      pointer('pointermove', 30);
      pointer('pointerup', 30);
      expect(changes.at(-1)).toEqual({ index: 0, x: 50, y: 30 });
      Object.defineProperty(image, 'naturalHeight', { configurable: true, value: 100 });
      const count = changes.length;
      slide.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true }));
      expect(changes).toHaveLength(count);
    });
  });

  describe('card mode', () => {
    it('shows the projected cards with the arrows and a dot per card', async () => {
      const fixture = TestBed.createComponent(CardHost);
      await fixture.whenStable();
      const element = fixture.nativeElement as HTMLElement;
      expect(element.querySelectorAll('.carousel-item')).toHaveLength(3);
      expect(element.querySelector('[aria-label="Anterior"]')).not.toBeNull();
      expect(element.querySelector('[aria-label="Siguiente"]')).not.toBeNull();
      const dots = Array.from(element.querySelectorAll<HTMLButtonElement>('.carousel-dot'));
      expect(dots.map((dot) => dot.getAttribute('aria-label'))).toEqual([
        'Elemento 1',
        'Elemento 2',
        'Elemento 3',
      ]);
      expect(dots[0]?.getAttribute('aria-selected')).toBe('true');

      dots[1]?.click();
      await fixture.whenStable();
      expect(dots[1]?.getAttribute('aria-selected')).toBe('true');
    });
  });
});
