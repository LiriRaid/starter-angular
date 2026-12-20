<div class="store-page" [attr.data-store-mode]="look().mode" [style]="pageStyle()">
  @for (entry of painted(); track entry.section.id;) {
    <section
      class="store-section"
      [class.is-header]="entry.section.type === 'header'"
      [class.is-filled]="entry.filled"
      [style]="entry.variables"
      [attr.data-store-section]="entry.section.id"
    >
      @switch (entry.section.type) {
        @case ('header') {
          <__PREFIX__-store-header-section [section]="entry.section" [look]="look()" [preview]="preview()" (modeChange)="modeChange.emit($event)" />
        }
        @case ('text') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-text-section [section]="entry.section" />
          }
        }
        @case ('multicolumn') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-multicolumn-section [section]="entry.section" [preview]="preview()" [device]="previewDevice()" (framingChange)="imageFramingChange.emit({ sectionId: entry.section.id, image: $event.image, device: previewDevice(), focus: $event.focus })" />
          }
        }
        @case ('timeline') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-timeline-section [section]="entry.section" [preview]="preview()" [device]="previewDevice()" (framingChange)="imageFramingChange.emit({ sectionId: entry.section.id, image: $event.image, device: previewDevice(), focus: $event.focus })" />
          }
        }
        @case ('carousel') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-carousel-section [section]="entry.section" [preview]="preview()" [device]="previewDevice()" (framingChange)="imageFramingChange.emit({ sectionId: entry.section.id, image: $event.image, device: previewDevice(), focus: $event.focus })" />
          }
        }
        @case ('image-banner') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-image-banner-section [section]="entry.section" [preview]="preview()" [device]="previewDevice()" (framingChange)="imageFramingChange.emit({ sectionId: entry.section.id, image: $event.image, device: previewDevice(), focus: $event.focus })" />
          }
        }
        @case ('image-with-text') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-image-with-text-section [section]="entry.section" [preview]="preview()" [device]="previewDevice()" (framingChange)="imageFramingChange.emit({ sectionId: entry.section.id, image: $event.image, device: previewDevice(), focus: $event.focus })" />
          }
        }
        @case ('split-banner') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-split-banner-section [section]="entry.section" [preview]="preview()" [device]="previewDevice()" (framingChange)="imageFramingChange.emit({ sectionId: entry.section.id, image: $event.image, device: previewDevice(), focus: $event.focus })" />
          }
        }
        @case ('two-images') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-two-images-section [section]="entry.section" [preview]="preview()" [device]="previewDevice()" (framingChange)="imageFramingChange.emit({ sectionId: entry.section.id, image: $event.image, device: previewDevice(), focus: $event.focus })" />
          }
        }
        @case ('four-images') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-four-images-section [section]="entry.section" [preview]="preview()" [device]="previewDevice()" (framingChange)="imageFramingChange.emit({ sectionId: entry.section.id, image: $event.image, device: previewDevice(), focus: $event.focus })" />
          }
        }
        @case ('gallery') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-gallery-section [section]="entry.section" [preview]="preview()" [device]="previewDevice()" (framingChange)="imageFramingChange.emit({ sectionId: entry.section.id, image: $event.image, device: previewDevice(), focus: $event.focus })" />
          }
        }
        @case ('catalog') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-catalog-section [section]="entry.section" [preview]="preview()" [device]="previewDevice()" (framingChange)="imageFramingChange.emit({ sectionId: entry.section.id, image: $event.image, device: previewDevice(), focus: $event.focus })" />
          }
        }
        @case ('product-carousel') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-product-carousel-section [section]="entry.section" [preview]="preview()" [device]="previewDevice()" (framingChange)="imageFramingChange.emit({ sectionId: entry.section.id, image: $event.image, device: previewDevice(), focus: $event.focus })" />
          }
        }
        @case ('collection-list') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-collection-list-section [section]="entry.section" />
          }
        }
        @case ('featured-product') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-featured-product-section [section]="entry.section" [preview]="preview()" [device]="previewDevice()" (framingChange)="imageFramingChange.emit({ sectionId: entry.section.id, image: $event.image, device: previewDevice(), focus: $event.focus })" (addToCart)="addToCart.emit($event)" />
          }
        }
        @case ('newsletter') {
          @defer (on idle; when preview(); hydrate on viewport; hydrate when entry.eager; prefetch when interacted()) {
            <__PREFIX__-store-newsletter-section [section]="entry.section" (subscribe)="newsletterSubscribe.emit($event)" />
          }
        }
      }
    </section>
  }
</div>
