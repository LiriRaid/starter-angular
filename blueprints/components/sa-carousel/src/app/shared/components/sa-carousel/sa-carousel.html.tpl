@if (mode() === 'card') {
  <div class="carousel-root carousel-root--card relative w-full">
    <div
      class="carousel-track relative w-full h-full min-h-[inherit] overflow-visible select-none cursor-grab active:cursor-grabbing"
      (click)="onTrackClick($event)"
      (mousedown)="onMouseDown($event)"
      (mousemove)="onMouseMove($event)"
      (mouseup)="onMouseUp($event)"
      (mouseleave)="onTrackMouseLeave()"
      (touchstart)="onTouchStart($event)"
      (touchend)="onTouchEnd($event)"
    >
      <ng-content select="[saCarouselItem]"></ng-content>
    </div>

    @if (itemsLength() > 1) {
      <button
        type="button"
        class="nav-btn nav-btn--prev"
        (click)="prev(); $event.stopPropagation()"
        aria-label="Anterior" saTooltip="Anterior">
        <sa-icon name="ChevronLeft" size="16" />
      </button>

      <button
        type="button"
        class="nav-btn nav-btn--next"
        (click)="next(); $event.stopPropagation()"
        aria-label="Siguiente" saTooltip="Siguiente">
        <sa-icon name="ChevronRight" size="16" />
      </button>

      <div
        class="carousel-dots absolute left-1/2 z-65 flex -translate-x-1/2"
        role="tablist"
        aria-label="Navegar elementos"
      >
        @for (item of cardItems(); track $index) {
          <button
            type="button"
            class="carousel-dot"
            [class.carousel-dot--active]="$index === currentIndex()"
            role="tab"
            [attr.aria-selected]="$index === currentIndex()"
            [attr.aria-label]="'Elemento ' + ($index + 1)"
            (click)="goTo($index); $event.stopPropagation()" [saTooltip]="'Elemento ' + ($index + 1)"></button>
        }
      </div>
    }
  </div>
} @else {
  @if (images().length) {
    <div
      class="carousel-root carousel-root--screenshot relative w-full overflow-hidden"
      [class.carousel-root--screenshot-preview]="isScreenshotPreviewVisible()"
      (click)="onScreenshotRootInteraction($event)"
      (mousedown)="onScreenshotRootInteraction($event)"
      (mousemove)="onScreenshotRootInteraction($event)"
      (mouseup)="onScreenshotRootInteraction($event)"
      (mouseleave)="hideScreenshotPreview()"
      (touchstart)="onScreenshotRootInteraction($event)"
      (touchmove)="onScreenshotRootInteraction($event)"
      (touchend)="onScreenshotRootInteraction($event)"
    >
      <div
        class="carousel-slides relative w-full h-full overflow-hidden cursor-grab select-none active:cursor-grabbing"
        [class.is-placed]="slidesPlaced()"
        (mousedown)="onMouseDown($event)"
        (mousemove)="onMouseMove($event)"
        (mouseup)="onMouseUp($event)"
        (mouseleave)="onTrackMouseLeave()"
        (touchstart)="onTouchStart($event)"
        (touchend)="onTouchEnd($event)"
      >
        @for (img of images(); track $index) {
          <div
            #slideRef
            class="carousel-slide absolute inset-0 w-full h-full overflow-hidden cursor-pointer"
            [attr.tabindex]="framingEnabled() && $index === currentIndex() ? 0 : null"
            [attr.aria-label]="
              framingEnabled() ? 'Ajustar imagen con las flechas o arrastrando' : null
            "
            (pointerdown)="startImageFraming($event, $index)"
            (pointermove)="moveImageFraming($event)"
            (pointerup)="endImageFraming($event)"
            (pointercancel)="endImageFraming($event)"
            (keydown)="onImageFramingKey($event, $index)"
            (click)="onSlideClick($event)"
            draggable="false"
          >
            <!-- La primera es lo primero que se ve: se pide antes que nada; las demás, cuando haga falta. -->
            @if (!framingEnabled()) {
              <!-- El navegador elige una de las dos y solo descarga esa. -->
              <picture class="contents">
                @if (narrowImages()[$index]; as narrow) {
                  <source media="(max-width: 575px)" [attr.srcset]="narrow" />
                }
                <img
                  [attr.src]="img"
                  [alt]="'Imagen ' + ($index + 1)"
                  [style.object-position]="(imageFocusX()[$index] ?? 50) + '% ' + (imageFocusY()[$index] ?? 50) + '%'"
                  [style.transform-origin]="(imageFocusX()[$index] ?? 50) + '% ' + (imageFocusY()[$index] ?? 50) + '%'"
                  class="carousel-img block w-full h-full object-cover pointer-events-none select-none"
                  draggable="false"
                  [attr.loading]="$index === 0 ? 'eager' : 'lazy'"
                  [attr.fetchpriority]="$index === 0 ? 'high' : 'low'"
                  decoding="async"
                  (dragstart)="$event.preventDefault()"
                />
              </picture>
            } @else {
              <img
                [src]="img"
                [alt]="'Imagen ' + ($index + 1)"
                [style.object-position]="(imageFocusX()[$index] ?? 50) + '% ' + (imageFocusY()[$index] ?? 50) + '%'"
                [style.transform-origin]="(imageFocusX()[$index] ?? 50) + '% ' + (imageFocusY()[$index] ?? 50) + '%'"
                class="carousel-img block w-full h-full object-cover pointer-events-none select-none"
                [class.is-wide]="!!narrowImages()[$index]"
                draggable="false"
                loading="eager"
                decoding="async"
                (dragstart)="$event.preventDefault()"
              />
              @if (narrowImages()[$index]; as narrow) {
                <img
                  [src]="narrow"
                  [style.object-position]="(imageFocusX()[$index] ?? 50) + '% ' + (imageFocusY()[$index] ?? 50) + '%'"
                  [alt]="'Imagen ' + ($index + 1)"
                  class="carousel-img is-narrow w-full h-full object-cover pointer-events-none select-none"
                  draggable="false"
                  loading="lazy"
                  decoding="async"
                />
              }
            }
          </div>
        }
      </div>

      <button
        type="button"
        class="expand-btn"
        (click)="onExpandClick($event)"
        aria-label="Ver en pantalla completa" saTooltip="Ver en pantalla completa">
        <sa-icon name="ZoomIn" size="22" />
      </button>

      @if (images().length > 1) {
        <nav class="slide-nav absolute z-45 flex" aria-label="Navegar imágenes">
          @for (img of images(); track $index) {
            <button
              type="button"
              class="slide-nav-item"
              [attr.aria-label]="'Ir a imagen ' + ($index + 1)"
              [attr.aria-current]="$index === currentIndex() ? 'true' : null"
              (click)="onScreenshotDotClick($event, $index)" [saTooltip]="'Ir a imagen ' + ($index + 1)">
              <span class="slide-nav-fill" #navFillRef></span>
            </button>
          }
        </nav>

        <div class="carousel-counter absolute z-45" aria-live="polite" aria-atomic="true">
          {{ currentIndex() + 1 }} / {{ images().length }}
        </div>
      }
    </div>
  } @else {
    <div
      class="carousel-empty flex aspect-video flex-col items-center justify-center gap-2.5 rounded-(--carousel-radius) border-2 border-dashed border-(--app-border-color) bg-(--app-panel-muted-bg) text-(--app-text-muted) text-[0.8125rem]"
    >
      <sa-icon name="Image" size="36" />
      <span>Sin imágenes</span>
    </div>
  }
}

<ng-template #fullscreenTemplate>
  @if (fullscreenSrc()) {
    <div
      class="fullscreen-overlay fixed inset-0 z-99999 flex items-center justify-center px-5 pt-16 pb-13"
      [class.store-carousel-fullscreen]="fullscreenCover()"
      role="dialog"
      aria-modal="true"
      aria-label="Vista completa"
      tabindex="-1"
      (click)="closeFullscreen()"
      (keydown)="onFullscreenKeydown($event)"
    >
      <div class="fullscreen-inner" [style.--slide-ratio]="fullscreenRatio()" (click)="$event.stopPropagation()">
        <div class="fullscreen-slides absolute inset-0 z-1 overflow-hidden">
          @for (img of images(); track $index) {
            <div
              #fullscreenSlideRef
              class="fullscreen-slide absolute inset-0 w-full h-full overflow-hidden"
              draggable="false"
            >
              <img
                [src]="(narrowView() && narrowImages()[$index]) || img"
                (load)="readRatio($event, $index)"
                [alt]="'Vista completa ' + ($index + 1)"
                [style.object-position]="(imageFocusX()[$index] ?? 50) + '% ' + (imageFocusY()[$index] ?? 50) + '%'"
                class="fullscreen-img block w-full h-full object-contain bg-(--app-panel-muted-bg) select-none"
                draggable="false"
                loading="eager"
                decoding="async"
                (dragstart)="$event.preventDefault()"
              />
            </div>
          }
        </div>

        <button
          type="button"
          class="fullscreen-close absolute top-3 right-3 z-100 w-7.5 h-7.5"
          (click)="closeFullscreen()"
          aria-label="Cerrar" saTooltip="Cerrar">
          <sa-icon name="X" size="16" />
        </button>

        @if (images().length > 1) {
          <button
            type="button"
            class="fullscreen-nav fullscreen-nav--prev"
            (click)="fullscreenPrev()"
            aria-label="Anterior" saTooltip="Anterior">
            <sa-icon name="ChevronLeft" size="16" />
          </button>

          <button
            type="button"
            class="fullscreen-nav fullscreen-nav--next"
            (click)="fullscreenNext()"
            aria-label="Siguiente" saTooltip="Siguiente">
            <sa-icon name="ChevronRight" size="16" />
          </button>

          <nav
            class="fullscreen-slide-nav absolute z-80 flex gap-1.25"
            aria-label="Navegar imágenes en pantalla completa"
          >
            @for (img of images(); track $index) {
              <button
                type="button"
                class="fullscreen-slide-nav-item relative flex-1 h-0.75 rounded-full overflow-hidden border-0 p-0 cursor-pointer"
                [attr.aria-label]="'Ir a imagen ' + ($index + 1)"
                [attr.aria-current]="$index === fullscreenActiveIndex() ? 'true' : null"
                (click)="fullscreenGoTo($index)" [saTooltip]="'Ir a imagen ' + ($index + 1)">
                <span class="fullscreen-slide-nav-fill" #fullscreenNavFillRef></span>
              </button>
            }
          </nav>

          <div class="fullscreen-counter absolute left-1/2 z-85 -translate-x-1/2 px-2.5 py-0.5">
            {{ fullscreenActiveIndex() + 1 }} / {{ images().length }}
          </div>
        }
      </div>
    </div>
  }
</ng-template>
