<div class="flex flex-col gap-6">
  <header>
    <h2 class="text-body-2-bold text-(--app-text-color)">Personalización de tema</h2>
    <p class="text-caption-2-regular text-(--app-text-subtle)">
      El color y el modo se guardan al elegirlos. Los colores que se ofrecen se agregan, se apagan y
      se borran en «Editar colores», y se guardan con «Guardar cambios».
    </p>
  </header>

  <div class="flex flex-col gap-4" data-theme-settings-container>
    <div class="flex flex-col gap-4" data-backoffice-palette-group>
      <header>
        <h3 class="text-caption-1-bold text-(--app-text-color)">Paleta de colores para Backoffice</h3>
        <p class="text-caption-2-regular text-(--app-text-subtle)">Esta paleta es independiente de la del Ecommerce y define los colores del Backoffice.</p>
      </header>
      <section class="flex flex-col gap-2">
        <div class="flex items-center justify-between gap-3">
          <span class="text-caption-1-semibold text-(--app-text-color)">Color principal</span>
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
        <__PREFIX__-color-swatches [colors]="themeService.primaryColors()"
        [current]="themeService.primaryColorKey()" label="Color principal"
        (chosen)="themeService.applyColor($event)" />
        @if (editing() === 'primary') {
          <__PREFIX__-palette-editor group="primary" />
        }
      </section>
      <sa-divider class="!my-0 !px-0" />
      <section class="flex flex-col gap-2">
        <div class="flex items-center justify-between gap-3">
          <span class="text-caption-1-semibold text-(--app-text-color)">Superficie</span>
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
        <__PREFIX__-color-swatches [colors]="themeService.surfaceColors()"
        [current]="themeService.surfaceColorKey()" label="Superficie" itemLabel="Superficie"
        (chosen)="themeService.applySurface($event)" />
        @if (editing() === 'surface') {
          <__PREFIX__-palette-editor group="surface" />
        }
      </section>
    </div>

    <sa-divider class="!my-0 !px-0" />
    <section class="flex items-center justify-between gap-3" data-mode-group>
      <span class="text-caption-1-semibold text-(--app-text-color)">Modo de color</span>
      <__PREFIX__-mode-switch label="Modo de color" />
    </section>
  </div>
</div>
