<section class="preference-design flex min-h-0 flex-1 flex-col gap-5">
  <header>
    <h1 class="text-body-1-bold text-(--app-text-color)">Preferencias de Diseño</h1>
    <p class="text-caption-1-regular text-(--app-text-subtle)">
      Personaliza la apariencia y el comportamiento global de la aplicación. Los cambios se aplican
      en tiempo real.
    </p>
  </header>

  <div
    class="flex min-h-0 flex-1 flex-col rounded-xl border border-(--app-border-color) bg-(--app-panel-bg)"
  >
    <div class="shrink-0 border-b border-(--app-border-color) p-3">
      <sa-tabs
        [tabs]="tabs"
        [active]="activeTab()"
        (activeChange)="openTab($event, content)"
        ariaLabel="Preferencias de diseño"
      />
    </div>

    <div #content class="min-h-0 flex-1 overflow-y-auto p-5" data-tab-content>
      @switch (activeTab()) {
        @case ('appearance') {
          <__PREFIX__-appearance-tab />
        }
        @case ('theme') {
          <__PREFIX__-theme-tab />
        }
        @case ('ui') {
          <__PREFIX__-ui-tab />
        }
        @case ('other') {
          <__PREFIX__-other-tab />
        }
      }
    </div>

    <footer
      class="flex shrink-0 flex-wrap items-center justify-end gap-2 border-t border-(--app-border-color) p-3"
    >
      @if (designPreferences.saveFailed()) {
        <span class="mr-auto text-caption-2-regular text-(--app-text-subtle)" role="alert"
          >No se pudo guardar el diseño. Los cambios siguen en pantalla; vuelve a intentarlo.</span
        >
      } @else if (!designPreferences.canSave()) {
        <span class="mr-auto text-caption-2-regular text-(--app-text-subtle)"
          >No tienes permiso para guardar el diseño de la plataforma: tus cambios se ven solo hasta
          que recargues.</span
        >
      } @else if (designPreferences.hasChanges()) {
        <span class="mr-auto text-caption-2-regular text-(--app-text-subtle)"
          >Hay cambios sin guardar. Al guardar valen para toda la plataforma y los demás usuarios
          recibirán un aviso para recargar.</span
        >
      }
      <sa-button
        variant="outlined"
        size="medium"
        icon="Refresh"
        iconSize="16"
        label="Restablecer"
        [ariaLabel]="'Restablecer ' + activeLabel()"
        (onClick)="askReset()"
      />
      <sa-button
        size="medium"
        icon="CheckCircle"
        iconSize="16"
        label="Guardar cambios"
        [disabled]="!designPreferences.hasChanges() || !designPreferences.canSave()"
        (onClick)="save()"
      />
    </footer>
  </div>
</section>

<sa-modal
  [(visible)]="confirmingReset"
  title="Restablecer el tema"
  width="min(92vw, 28rem)"
  showFooter
>
  <p class="text-caption-1-regular text-(--app-text-color)">
    {{
      addedColors() === 1
        ? 'Se borrará el color que agregaste'
        : 'Se borrarán los ' + addedColors() + ' colores que agregaste'
    }}
    y todos los de la aplicación volverán a estar encendidos. Se guarda al momento para toda la
    plataforma y no se puede deshacer.
  </p>
  <div modal-footer class="flex flex-wrap justify-end gap-2">
    <sa-button
      variant="outlined"
      size="small"
      icon="X"
      label="Cancelar"
      (onClick)="confirmingReset.set(false)"
    />
    <sa-button severity="danger" size="small" icon="Trash2" label="Borrar y restablecer" (onClick)="reset()" />
  </div>
</sa-modal>
