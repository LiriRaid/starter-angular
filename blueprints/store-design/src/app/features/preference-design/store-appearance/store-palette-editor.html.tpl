<section class="flex flex-col gap-4" aria-labelledby="store-palette-title">
  <sa-divider class="!my-0 !px-0" data-store-palette-divider />
  <header>
    <h3 id="store-palette-title" class="text-caption-1-semibold text-(--app-text-color)">
      Paleta de colores para Ecommerce
    </h3>
    <p class="text-caption-2-regular text-(--app-text-subtle)">
      Esta paleta es independiente de la del backoffice y alimenta los colores que ofrecen las
      secciones de la tienda.
    </p>
  </header>
  <div class="flex flex-col gap-4">
    <section class="flex flex-col gap-2" aria-labelledby="store-primary-colors-title">
      <div class="flex items-center justify-between gap-3">
        <span id="store-primary-colors-title" class="text-caption-1-medium text-(--app-text-color)"
          >Color principal</span
        >
        <sa-button
          variant="outlined"
          size="xsmall"
          [icon]="editing() === 'primary' ? 'Check' : 'Palette'"
          iconSize="14"
          [label]="editing() === 'primary' ? 'Listo' : 'Editar colores'"
          ariaLabel="Editar los colores de Color principal"
          [ariaExpanded]="editing() === 'primary'"
          (onClick)="toggleEditor('primary')"
        />
      </div>
      <div
        class="flex flex-wrap gap-2.5"
        role="list"
        aria-label="Colores principales ofrecidos"
        data-store-color="primary"
      >
        @for (color of primaryColors(); track color.key) {
          <span
            class="size-7 shrink-0 rounded-full border border-(--app-border-color)"
            role="listitem"
            [attr.aria-label]="color.label"
            [title]="color.label"
            [style.background]="color.swatch"
          ></span>
        }
      </div>
      @if (editing() === 'primary') {
        <__PREFIX__-palette-editor group="primary" [source]="palette" />
      }
    </section>
    <sa-divider class="!my-0 !px-0" />
    <section class="flex flex-col gap-2" aria-labelledby="store-surface-colors-title">
      <div class="flex items-center justify-between gap-3">
        <span id="store-surface-colors-title" class="text-caption-1-medium text-(--app-text-color)"
          >Superficie</span
        >
        <sa-button
          variant="outlined"
          size="xsmall"
          [icon]="editing() === 'surface' ? 'Check' : 'Palette'"
          iconSize="14"
          [label]="editing() === 'surface' ? 'Listo' : 'Editar colores'"
          ariaLabel="Editar los colores de Superficie"
          [ariaExpanded]="editing() === 'surface'"
          (onClick)="toggleEditor('surface')"
        />
      </div>
      <div
        class="flex flex-wrap gap-2.5"
        role="list"
        aria-label="Colores de superficie ofrecidos"
        data-store-color="surface"
      >
        @for (color of surfaceColors(); track color.key) {
          <span
            class="size-7 shrink-0 rounded-full border border-(--app-border-color)"
            role="listitem"
            [attr.aria-label]="color.label"
            [title]="color.label"
            [style.background]="color.swatch"
          ></span>
        }
      </div>
      @if (editing() === 'surface') {
        <__PREFIX__-palette-editor group="surface" [source]="palette" />
      }
    </section>
  </div>
</section>
