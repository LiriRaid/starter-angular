import { Directive, ElementRef, inject } from '@angular/core';

@Directive({
  selector: '[saCarouselItem]',
  standalone: true,
  host: { class: 'carousel-item' },
})
export class SaCarouselItem {
  readonly elementRef = inject<ElementRef<HTMLElement>>(ElementRef);
}
