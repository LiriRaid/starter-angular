  <div class="product-top text-caption-1-regular">
    <nav class="product-path" aria-label="Ruta">
      <a href="/home" (click)="navigate($event, '/home')">Inicio</a>
      <span aria-hidden="true">/</span>
      <a href="/store" (click)="navigate($event, '/store')">Tienda</a>
      @if (product(); as item) {
        <span aria-hidden="true">/</span>
        <span aria-current="page">{{ item.name }}</span>
      }
    </nav>
    <a class="product-back" href="/store" (click)="navigate($event, '/store')"><sa-icon name="ArrowLeft" size="14" />Volver a Tienda</a>
  </div>

  @if (shown(); as shown) {
    @if (pending()) {
      <p class="sr-only" role="status">Cargando…</p>
    }
    <div [saSkeletonRegion]="pending()" [attr.inert]="pending() ? '' : null">
    <!-- Otro producto es otra ficha. La entrada la pone el fundido entre páginas: una subida propia se vería encima de él. -->
    @for (item of [shown]; track item.id) {
    <article class="product">
      <div class="product-media">
        @if (item.images[photo()]) {
          <span class="product-frame" data-sk-dynamic data-sk-box [attr.data-sold-out]="item.sizes.some(inStock) ? null : ''"><img class="product-photo" [appStorePhoto]="item.images[photo()]!" [photoWidth]="1200" [alt]="item.name" fetchpriority="high" /></span>
        } @else {
          <span class="product-photo product-empty" data-sk-dynamic data-sk-box><sa-icon name="Image" size="40" /></span>
        }
        @if (item.images.length > 1) {
          <div class="product-thumbs" role="group" aria-label="Fotos">
            @for (image of item.images; track image) {
              <button sa-button type="button" [class.is-selected]="$index === photo()" [attr.aria-pressed]="$index === photo()" [attr.aria-label]="'Foto ' + ($index + 1)" (click)="pickPhoto($index)" [saTooltip]="'Foto ' + ($index + 1)">
                <img [src]="sized(image, 160)" alt="" />
              </button>
            }
          </div>
        }
      </div>

      <div class="product-info">
        @if (item.brand; as brand) {
          <a class="product-brand text-caption-1-semibold" data-sk-dynamic [href]="brandPath(brand)" (click)="navigate($event, brandPath(brand))">{{ brand }}</a>
        }
        @if (item.type) {
          <span class="product-kind text-caption-2-semibold" data-sk-dynamic>{{ item.category ? item.category + ' · ' : '' }}{{ item.type }}</span>
        }
        <div class="product-title">
          <h1 class="store-heading text-caption-2-regular" data-sk-dynamic>{{ item.name }}</h1>
          <button sa-button type="button" class="product-like" [class.is-liked]="liked()" [attr.aria-pressed]="liked()" [attr.aria-label]="'Me gusta ' + item.name + (count() ? ' (' + count() + ')' : '')" (click)="like.emit()" saTooltip="Me gusta">
            <svg viewBox="0 0 24 24" [attr.fill]="liked() ? 'currentColor' : 'none'" stroke="currentColor" stroke-width="2" stroke-linejoin="round" aria-hidden="true"><path d="M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z" /></svg>
            @if (count()) {
              <span class="store-like-count" aria-hidden="true">{{ count() }}</span>
            }
          </button>
        </div>
        @if (item.description) {
          <section class="product-description">
            <h2 class="product-label text-caption-2-semibold">Descripción</h2>
            <p class="store-body" data-sk-dynamic data-sk-lines>{{ item.description }}</p>
          </section>
        }
        <p class="product-price" data-sk-dynamic>{{ price() }}</p>

        @if (item.sizes.length) {
          <div class="product-sizes">
            <span class="product-label text-caption-2-semibold">Variante {{ size() }}</span>
            <div role="group" aria-label="Variante" data-sk-dynamic data-sk-box="pill">
              @for (entry of item.sizes; track entry.size) {
                <button sa-button type="button" [class.is-selected]="entry.size === size()" [attr.aria-pressed]="entry.size === size()" [disabled]="entry.stock === 0" (click)="size.set(entry.size)">{{ entry.size }}</button>
              }
            </div>
          </div>
        }

        <p class="product-stock" data-sk-dynamic>{{ available() ? available() + ' en stock' : 'Agotado' }}</p>

        <div class="product-buy">
          <div class="product-quantity" data-sk-dynamic data-sk-box="pill">
            <button sa-button type="button" aria-label="Una menos" [disabled]="quantity() <= 1" (click)="step(-1)" saTooltip="Una menos"><sa-icon name="Minus" size="16" /></button>
            <span aria-live="polite">{{ quantity() }}</span>
            <button sa-button type="button" aria-label="Una más" [disabled]="quantity() >= available()" (click)="step(1)" saTooltip="Una más"><sa-icon name="Plus" size="16" /></button>
          </div>
          <sa-button class="product-add" data-sk-dynamic data-sk-box="pill" styleClass="store-button" icon="ShoppingCart" [label]="available() ? 'Agregar al carrito' : 'No disponible'" [disabled]="!available()" (onClick)="choose(add)" />
        </div>
        <sa-button class="product-now" data-sk-dynamic data-sk-box="pill" variant="outlined" styleClass="product-outlined" label="Comprar ahora" [disabled]="!available()" (onClick)="choose(buy)" />

        <p class="product-shipping text-caption-1-regular"><sa-icon name="Truck" size="18" /><span>El envío se cobra aparte según tu zona. Se paga por transferencia.</span></p>

      </div>
    </article>
    }
    </div>

    <div [saSkeletonRegion]="suggesting() || pending()">
      @if (suggesting() || pending()) {
        <section class="product-related" aria-hidden="true">
          <h2 class="store-title">Te pueden interesar</h2>
          <div class="product-related-grid" inert>
            @for (slot of placeholders; track slot.id) {
              <__PREFIX__-store-product-card data-sk-row [product]="slot" />
            }
          </div>
        </section>
      } @else if (related().length) {
        <section class="product-related" [appStoreAnimate]="'up'" aria-labelledby="product-related-title">
          <h2 id="product-related-title" class="store-title">Te pueden interesar</h2>
          <div class="product-related-grid">
            @for (other of related(); track other.id) {
              <__PREFIX__-store-product-card [product]="other" />
            }
          </div>
        </section>
      }
    </div>
  } @else if (missing()) {
    <div class="product-missing">
      <p>Este producto ya no está en la tienda.</p>
      <a href="/store" (click)="navigate($event, '/store')">Ver la tienda</a>
    </div>
  } @else if (failed()) {
    <div class="product-missing" role="alert">
      <p>No pudimos cargar el producto.</p>
      <sa-button variant="outlined" styleClass="product-outlined" label="Reintentar" (onClick)="retry.emit()" />
    </div>
  }
