<div class="store-preview" [class.is-mobile]="mobile()">
  @for (section of visible(); track section.id) {
    <section class="store-preview-section" [attr.data-preview-section]="section.id">
      @switch (section.type) {
        @case ('text') {
          <div class="store-preview-text" [class.is-centered]="text(section, 'alignment') === 'center'">
            @if (text(section, 'eyebrow')) {
              <p class="store-preview-eyebrow">{{ text(section, 'eyebrow') }}</p>
            }
            @if (text(section, 'heading')) {
              <h2 class="store-preview-heading">{{ text(section, 'heading') }}</h2>
            }
            @for (paragraph of paragraphs(section, 'body'); track $index) {
              <p class="store-preview-body">{{ paragraph }}</p>
            }
            @if (text(section, 'buttonLabel') && text(section, 'buttonHref')) {
              <span class="store-preview-button">{{ text(section, 'buttonLabel') }}</span>
            }
          </div>
        }
        @case ('carousel') {
          <div class="store-preview-carousel" [attr.data-height]="text(section, 'height')">
            <sa-carousel [images]="images(section)" [autoPlay]="section.settings['autoplay'] === true" [autoPlayDuration]="intervalMs(section)" />
            @if (items(section, 'slides')[0]; as slide) {
              <div class="store-preview-overlay">
                @if (slide['heading']) {
                  <h2 class="store-preview-heading">{{ slide['heading'] }}</h2>
                }
                @if (slide['body']) {
                  <p class="store-preview-body">{{ slide['body'] }}</p>
                }
              </div>
            }
          </div>
        }
        @case ('four-images') {
          @if (text(section, 'heading')) {
            <h2 class="store-preview-title">{{ text(section, 'heading') }}</h2>
          }
          <div class="store-preview-grid" [style.--columns]="mobile() ? 2 : 4">
            @for (item of items(section, 'items'); track $index) {
              <figure class="store-preview-tile">
                <img [src]="item['imageUrl']" alt="" />
                @if (item['caption']) {
                  <figcaption>{{ item['caption'] }}</figcaption>
                }
              </figure>
            }
          </div>
        }
        @case ('two-images') {
          <div class="store-preview-grid" [style.--columns]="mobile() ? 1 : 2">
            @for (item of items(section, 'items'); track $index) {
              <figure class="store-preview-banner">
                <img [src]="item['imageUrl']" alt="" />
                @if (item['heading']) {
                  <figcaption>{{ item['heading'] }}</figcaption>
                }
              </figure>
            }
          </div>
        }
        @case ('gallery') {
          @if (text(section, 'heading')) {
            <h2 class="store-preview-title">{{ text(section, 'heading') }}</h2>
          }
          <div class="store-preview-grid" [style.--columns]="columns(section)">
            @for (image of items(section, 'images'); track $index) {
              <img class="store-preview-photo" [src]="image['imageUrl']" [alt]="image['alt']" />
            }
          </div>
        }
        @case ('catalog') {
          <div class="store-preview-row">
            <h2 class="store-preview-title">{{ text(section, 'heading') }}</h2>
            @if (text(section, 'buttonLabel')) {
              <span class="store-preview-link">{{ text(section, 'buttonLabel') }} <sa-icon name="ArrowRight" size="14" /></span>
            }
          </div>
          <div class="store-preview-grid" [style.--columns]="mobile() ? 2 : 4">
            @for (product of products(section); track $index) {
              <div class="store-preview-product">
                <img [src]="product.image" alt="" />
                <span class="store-preview-product-name">{{ product.name }}</span>
                <span class="store-preview-product-price">{{ product.price }}</span>
              </div>
            }
          </div>
        }
      }
    </section>
  } @empty {
    <div class="store-preview-empty">
      <sa-icon name="Monitor" size="32" color="var(--app-text-subtle)" />
      <p>Las secciones visibles de la portada se ven aquí mientras las editas.</p>
    </div>
  }
</div>
