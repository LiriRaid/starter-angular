<div class="flex flex-col gap-5" data-store-colors>
  <__PREFIX__-store-palette-editor />
  <section
    class="flex flex-col gap-4 rounded-2xl border border-(--app-border-color) bg-(--app-panel-bg) p-4"
  >
    <sa-tabs
      [tabs]="modes"
      [active]="design.mode()"
      (activeChange)="showMode($event)"
      size="compact"
      ariaLabel="Modo de la tienda"
    />
    @for (part of parts; track part.id) {
      <__PREFIX__-store-color-select
        [inputId]="'store-color-' + part.id"
        [label]="part.label"
        [place]="part.id"
        [autoLabel]="part.auto"
        [value]="design.theme()[design.mode()][part.id]"
        (valueChange)="design.setPartColor(design.mode(), part.id, $event)"
      />
    }
    <p class="text-caption-2-regular text-(--app-text-subtle)">
      Los textos y los bordes se calculan a partir del fondo para que se lean. Una sección puede
      llevar sus propios colores desde su tarjeta.
    </p>
  </section>

  <section
    class="flex flex-col gap-4 rounded-2xl border border-(--app-border-color) bg-(--app-panel-bg) p-4"
  >
    <sa-select
      inputId="store-default-mode"
      label="La tienda abre en"
      variant="on"
      [options]="modeOptions"
      optionLabel="label"
      optionValue="value"
      [searchable]="false"
      [ngModel]="design.theme().defaultMode"
      (ngModelChange)="design.setTheme({ defaultMode: $event })"
    />
    <label
      class="flex items-center justify-between gap-3 text-caption-1-regular text-(--app-text-color)"
    >
      El visitante puede cambiar entre claro y oscuro
      <sa-toggle
        class="flex shrink-0"
        [checked]="design.theme().visitorSwitch"
        ariaLabel="El visitante puede cambiar entre claro y oscuro"
        (changed)="design.setTheme({ visitorSwitch: $event })"
      />
    </label>
  </section>
</div>
