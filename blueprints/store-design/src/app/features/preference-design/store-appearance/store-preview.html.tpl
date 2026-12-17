<div class="store-preview" [class.is-mobile]="mobile()" [style]="pageStyle()">
  @for (section of visible(); track section.id) {
    <section class="store-preview-section" [class.is-header]="section.type === 'header'" [class.is-filled]="section.paint.filled" [style]="section.paint.variables" [attr.data-preview-section]="section.id">
      @switch (section.type) {
        @case ('header') {
          <sa-site-header
            class="store-preview-header"
            [brand]="text(section, 'brand')"
            [logoUrl]="text(section, 'logoUrl') || undefined"
            [links]="headerLinks(section)"
            [actions]="headerActions(section)"
            [mode]="text(section, 'mode') === 'fixed' ? 'fixed' : 'pill'"
            ariaLabel="Navegación de la tienda"
            (navigate)="$event.event.preventDefault()"
            (actionClick)="onHeaderAction($event)"
          />
        }
        @case ('text') {
          <div class="store-preview-text" [class.is-centered]="text(section, 'alignment') === 'center'" [class.is-right]="text(section, 'alignment') === 'right'">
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
        @case ('multicolumn') {
          @if (text(section, 'heading')) {
            <h2 class="store-preview-title">{{ text(section, 'heading') }}</h2>
          }
          @for (paragraph of paragraphs(section, 'body'); track $index) {
            <p class="store-preview-body">{{ paragraph }}</p>
          }
          <div class="store-preview-grid" [style.--columns]="mobile() ? 1 : columns(section)">
            @for (block of items(section, 'blocks'); track $index) {
              <div class="store-preview-column" [class.is-card]="text(section, 'style') === 'card'">
                @if (block['imageUrl']) {
                  <img [src]="block['imageUrl']" alt="" />
                }
                @if (block['title']) {
                  <h3 class="store-preview-column-title">{{ block['title'] }}</h3>
                }
                @if (block['body']) {
                  <p class="store-preview-body">{{ block['body'] }}</p>
                }
                @if (block['href']) {
                  <span class="store-preview-link">Ver más <sa-icon name="ArrowRight" size="14" /></span>
                }
              </div>
            }
          </div>
        }
        @case ('timeline') {
          @if (text(section, 'heading')) {
            <h2 class="store-preview-title" [class.is-centered]="text(section, 'layout') === 'alternating'">{{ text(section, 'heading') }}</h2>
          }
          <sa-timeline class="store-preview-timeline" [items]="milestones(section)" [layout]="text(section, 'layout') === 'alternating' ? 'alternating' : 'stacked'" [ariaLabel]="text(section, 'heading') || undefined" />
        }
        @case ('image-banner') {
          <div class="store-preview-image-banner" [attr.data-height]="text(section, 'height')" [attr.data-position]="text(section, 'contentPosition')">
            @if (text(section, 'imageUrl')) {
              <img [src]="text(section, 'imageUrl')" alt="" />
            }
            <div class="store-preview-image-banner-veil" [style.opacity]="overlay(section)"></div>
            <div class="store-preview-image-banner-content">
              @if (text(section, 'heading')) {
                <h2 class="store-preview-heading">{{ text(section, 'heading') }}</h2>
              }
              @for (paragraph of paragraphs(section, 'body'); track $index) {
                <p class="store-preview-body">{{ paragraph }}</p>
              }
              @if (text(section, 'buttonLabel') && text(section, 'buttonHref')) {
                <span class="store-preview-button is-light">{{ text(section, 'buttonLabel') }}</span>
              }
            </div>
          </div>
        }
        @case ('image-with-text') {
          <div class="store-preview-split" [class.is-reversed]="text(section, 'imagePosition') === 'right'" [class.is-stacked]="mobile()">
            @if (text(section, 'imageUrl')) {
              <img [src]="text(section, 'imageUrl')" [alt]="text(section, 'imageAlt')" />
            }
            <div class="store-preview-text">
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
                <span class="store-preview-button self-start">{{ text(section, 'buttonLabel') }}</span>
              }
            </div>
          </div>
        }
        @case ('split-banner') {
          <div class="store-preview-split-banner" [class.is-stacked]="mobile()">
            @if (text(section, 'imageUrl')) {
              <img [src]="text(section, 'imageUrl')" alt="" />
            }
            <p class="store-preview-split-banner-text">{{ text(section, 'text') }}</p>
          </div>
        }
        @case ('product-carousel') {
          <div class="store-preview-row">
            <h2 class="store-preview-title">{{ text(section, 'heading') }}</h2>
            @if (text(section, 'buttonLabel')) {
              <span class="store-preview-link">{{ text(section, 'buttonLabel') }} <sa-icon name="ArrowRight" size="14" /></span>
            }
          </div>
          <div class="store-preview-strip-box">
            <div class="store-preview-strip" saStripScroller #row="saStripScroller" [style.--visible]="mobile() ? 2 : 4">
              @for (product of products(section); track $index) {
                <div class="store-preview-product">
                  <img [src]="product.image" alt="" />
                  <span class="store-preview-product-name">{{ product.name }}</span>
                  <span class="store-preview-product-price">{{ product.price }}</span>
                </div>
              }
            </div>
            <button type="button" class="store-preview-arrow" aria-label="Productos anteriores" [disabled]="row.atStart()" (click)="row.move(-1)">
              <sa-icon name="ChevronLeft" size="18" />
            </button>
            <button type="button" class="store-preview-arrow is-next" aria-label="Productos siguientes" [disabled]="row.atEnd()" (click)="row.move(1)">
              <sa-icon name="ChevronRight" size="18" />
            </button>
          </div>
        }
        @case ('collection-list') {
          @if (text(section, 'heading')) {
            <h2 class="store-preview-title">{{ text(section, 'heading') }}</h2>
          }
          <div class="store-preview-grid" [style.--columns]="mobile() ? 2 : 3">
            @for (collection of collections(section); track $index) {
              <figure class="store-preview-banner">
                <img [src]="collection.image" alt="" />
                <figcaption>{{ collection.name }}</figcaption>
              </figure>
            }
          </div>
        }
        @case ('featured-product') {
          @if (text(section, 'heading')) {
            <h2 class="store-preview-title">{{ text(section, 'heading') }}</h2>
          }
          <div class="store-preview-split" [class.is-stacked]="mobile()">
            <img [src]="featuredImage" alt="" />
            <div class="store-preview-text">
              <p class="store-preview-eyebrow">Producto de muestra</p>
              <h3 class="store-preview-heading">Bolso de cuero</h3>
              <p class="store-preview-product-price">$89.00</p>
              <p class="store-preview-body">Cuero curtido al vegetal, cosido a mano.</p>
              <span class="store-preview-button self-start">Agregar al carrito</span>
            </div>
          </div>
        }
        @case ('newsletter') {
          <div class="store-preview-newsletter">
            @if (text(section, 'heading')) {
              <h2 class="store-preview-heading">{{ text(section, 'heading') }}</h2>
            }
            @for (paragraph of paragraphs(section, 'body'); track $index) {
              <p class="store-preview-body">{{ paragraph }}</p>
            }
            <div class="store-preview-newsletter-form" [class.is-stacked]="mobile()">
              <span class="store-preview-newsletter-field">{{ text(section, 'placeholder') }}</span>
              <span class="store-preview-button">{{ text(section, 'buttonLabel') }}</span>
            </div>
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
