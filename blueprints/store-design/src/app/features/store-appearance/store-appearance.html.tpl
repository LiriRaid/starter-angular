<section class="flex min-h-0 flex-1 flex-col gap-5">
  <header>
    <h1 class="text-body-1-bold text-(--app-text-color)">Apariencia para Ecommerce</h1>
    <p class="text-caption-1-regular text-(--app-text-subtle)">
      Configura las secciones y los colores de la tienda.
    </p>
  </header>
  <__PREFIX__-store-appearance-tab />
  <footer
    class="flex shrink-0 flex-wrap items-center justify-end gap-2 border-t border-(--app-border-color) p-3"
  >
    @if (preferences.saveFailed()) {
      <span class="mr-auto text-caption-2-regular text-(--app-text-subtle)" role="alert"
        >No se pudo guardar el diseño. Vuelve a intentarlo.</span
      >
    } @else if (!preferences.canSave()) {
      <span class="mr-auto text-caption-2-regular text-(--app-text-subtle)"
        >No tienes permiso para guardar los cambios.</span
      >
    } @else if (preferences.hasChanges()) {
      <span class="mr-auto text-caption-2-regular text-(--app-text-subtle)"
        >Hay cambios sin guardar.</span
      >
    }
    <sa-button
      variant="outlined"
      size="medium"
      icon="Refresh"
      label="Restablecer"
      ariaLabel="Restablecer la última acción"
      [disabled]="!design.canUndo()"
      (onClick)="restore()"
    />
    <sa-button
      size="medium"
      icon="CheckCircle"
      label="Guardar cambios"
      [disabled]="!preferences.hasChanges() || !preferences.canSave()"
      (onClick)="save()"
    />
  </footer>
</section>

<__PREFIX__-media-decision-dialog />
