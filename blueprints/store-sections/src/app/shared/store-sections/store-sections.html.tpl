<div class="store-page text-caption-1-regular" [attr.data-store-mode]="look().mode" [style]="pageStyle()" [style.--store-brand-font]="brandFont()">
  @for (entry of painted(); track entry.section.id) {
    <section
      class="store-section"
      [id]="'s' + entry.section.id"
      [appStoreAnimate]="entry.animation"
      [appStoreFirst]="entry.eager"
      [preview]="preview()"
      [class.is-header]="entry.section.type === 'header'"
      [class.is-footer]="entry.section.type === 'footer'"
      [class.is-below-fold]="!preview() && $index > 2 && entry.section.type !== 'footer'"
      [class.store-enter]="entry.animation !== 'none'"
      [attr.data-enter]="entry.animation"
      [class.is-filled]="entry.filled"
      [class.is-full]="entry.full"
      [class.is-flush-top]="entry.flushTop"
      [class.is-flush-bottom]="entry.flushBottom"
      [style]="entry.variables"
      [attr.data-store-section]="entry.section.id"
      [attr.data-mobile-sizes]="entry.mobileSizes"
    >
      @switch (entry.section.type) {
        @case ('header') {
          <__PREFIX__-store-header-section
            [section]="entry.section"
            [look]="look()"
            [preview]="preview()"
            [previewPath]="previewPath()"
            (modeChange)="modeChange.emit($event)"
          />
        }
        @case ('text') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-text-section [section]="entry.section" />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('multicolumn') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-multicolumn-section
              [section]="entry.section"
              [preview]="preview()"
              [device]="previewDevice()"
              (framingChange)="
                imageFramingChange.emit({
                  sectionId: entry.section.id,
                  image: $event.image,
                  device: previewDevice(),
                  focus: $event.focus,
                })
              "
            />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('timeline') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-timeline-section
              [section]="entry.section"
              [preview]="preview()"
              [device]="previewDevice()"
              (framingChange)="
                imageFramingChange.emit({
                  sectionId: entry.section.id,
                  image: $event.image,
                  device: previewDevice(),
                  focus: $event.focus,
                })
              "
            />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('carousel') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-carousel-section
              [section]="entry.section"
              [preview]="preview()"
              [device]="previewDevice()"
              (framingChange)="
                imageFramingChange.emit({
                  sectionId: entry.section.id,
                  image: $event.image,
                  device: previewDevice(),
                  focus: $event.focus,
                })
              "
            />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('image-banner') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-image-banner-section
              [section]="entry.section"
              [preview]="preview()"
              [device]="previewDevice()"
              (framingChange)="
                imageFramingChange.emit({
                  sectionId: entry.section.id,
                  image: $event.image,
                  device: previewDevice(),
                  focus: $event.focus,
                })
              "
            />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('image-with-text') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-image-with-text-section
              [section]="entry.section"
              [preview]="preview()"
              [device]="previewDevice()"
              (framingChange)="
                imageFramingChange.emit({
                  sectionId: entry.section.id,
                  image: $event.image,
                  device: previewDevice(),
                  focus: $event.focus,
                })
              "
            />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('split-banner') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-split-banner-section
              [section]="entry.section"
              [preview]="preview()"
              [device]="previewDevice()"
              (framingChange)="
                imageFramingChange.emit({
                  sectionId: entry.section.id,
                  image: $event.image,
                  device: previewDevice(),
                  focus: $event.focus,
                })
              "
            />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('two-images') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-two-images-section
              [section]="entry.section"
              [preview]="preview()"
              [device]="previewDevice()"
              (framingChange)="
                imageFramingChange.emit({
                  sectionId: entry.section.id,
                  image: $event.image,
                  device: previewDevice(),
                  focus: $event.focus,
                })
              "
            />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('four-images') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-four-images-section
              [section]="entry.section"
              [preview]="preview()"
              [device]="previewDevice()"
              (framingChange)="
                imageFramingChange.emit({
                  sectionId: entry.section.id,
                  image: $event.image,
                  device: previewDevice(),
                  focus: $event.focus,
                })
              "
            />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('gallery') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-gallery-section
              [section]="entry.section"
              [preview]="preview()"
              [device]="previewDevice()"
              (framingChange)="
                imageFramingChange.emit({
                  sectionId: entry.section.id,
                  image: $event.image,
                  device: previewDevice(),
                  focus: $event.focus,
                })
              "
            />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('catalog') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-catalog-section
              [section]="entry.section"
              [preview]="preview()"
              [device]="previewDevice()"
              (framingChange)="
                imageFramingChange.emit({
                  sectionId: entry.section.id,
                  image: $event.image,
                  device: previewDevice(),
                  focus: $event.focus,
                })
              "
            />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('product-carousel') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-product-carousel-section
              [section]="entry.section"
              [preview]="preview()"
              [device]="previewDevice()"
              (framingChange)="
                imageFramingChange.emit({
                  sectionId: entry.section.id,
                  image: $event.image,
                  device: previewDevice(),
                  focus: $event.focus,
                })
              "
            />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('collection-list') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-collection-list-section [section]="entry.section" />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('featured-product') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-featured-product-section
              [section]="entry.section"
              [preview]="preview()"
              [device]="previewDevice()"
              (framingChange)="
                imageFramingChange.emit({
                  sectionId: entry.section.id,
                  image: $event.image,
                  device: previewDevice(),
                  focus: $event.focus,
                })
              "
              (addToCart)="addToCart.emit($event)"
            />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('announcement') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-announcement-section [section]="entry.section" />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('benefits') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-benefits-section [section]="entry.section" />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('faq') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-faq-section [section]="entry.section" />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('shop') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-shop-section [section]="entry.section" />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('contact') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-contact-section [section]="entry.section" />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
        @case ('footer') {
          @defer (
            on idle;
            when preview() || entry.eager;
            hydrate on viewport;
            hydrate when entry.eager;
            prefetch when interacted()
          ) {
            <__PREFIX__-store-footer-section [section]="entry.section" (subscribe)="newsletterSubscribe.emit($event)" />
          } @error {
            <p class="store-section-failed">No se pudo cargar esta parte. Recarga la página.</p>
          }
        }
      }
    </section>
  }
</div>
