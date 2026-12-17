<div class="flex flex-col gap-4 rounded-xl border border-(--app-border-color) bg-(--app-panel-muted-bg) p-4" data-palette-editor>
  <ul class="grid grid-cols-[repeat(auto-fill,minmax(13rem,1fr))] gap-2">
    @for (color of colors(); track color.key) {
      @let enabled = service.isEnabled(group(), color.key);
      @let last = service.isLast(group(), color.key);
      <li class="flex min-w-0 items-center gap-2.5 rounded-lg border border-(--app-border-color) bg-(--app-panel-bg) px-2.5 py-2" [attr.data-color]="color.key">
        <span class="size-6 shrink-0 rounded-full border border-(--app-border-color)" [class.opacity-35]="!enabled" [style.background]="color.swatch"></span>
        <span class="flex min-w-0 flex-1 flex-col">
          <span class="truncate text-caption-1-medium" [class]="enabled ? 'text-(--app-text-color)' : 'text-(--app-text-subtle)'">{{ color.label }}</span>
          <span class="text-caption-2-regular text-(--app-text-subtle)">{{ color.swatch }}</span>
        </span>
        @if (color.custom) {
          <sa-button variant="text" severity="danger" size="xsmall" icon="Trash2" iconSize="14" [ariaLabel]="'Borrar ' + color.label" [disabled]="last" (onClick)="service.remove(group(), color.key)" />
        }
        <sa-toggle class="flex shrink-0" [checked]="enabled" [disabled]="last" [ariaLabel]="'Ofrecer ' + color.label" (changed)="service.toggle(group(), color.key)" />
      </li>
    }
  </ul>

  @if (isFull()) {
    <p class="text-caption-2-regular text-(--app-text-subtle)">La paleta está llena: borra un color agregado para sumar otro.</p>
  } @else {
    <form class="grid grid-cols-[2.5rem_minmax(0,1fr)] items-center gap-3 sm:grid-cols-[2.5rem_minmax(0,14rem)_minmax(0,10rem)_max-content]" novalidate (submit)="add($event)">
      <input type="color" class="size-10 cursor-pointer rounded-lg border border-(--app-border-color) bg-(--app-panel-bg) p-1 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-(--sa-primary-color)" aria-label="Elegir el color nuevo" [value]="picked()" (input)="setHex($any($event.target).value)" />
      <sa-input [inputId]="'palette-' + group() + '-name'" label="Nombre" variant="on" [value]="name()" (valueChange)="name.set($event)" />
      <sa-input class="col-start-2 sm:col-start-auto" [inputId]="'palette-' + group() + '-hex'" label="Color (#rrggbb)" variant="on" [value]="hex()" (valueChange)="setHex($event)" />
      <sa-button class="col-start-2 justify-self-start sm:col-start-auto" type="submit" variant="outlined" size="small" icon="Plus" iconSize="16" label="Agregar color" />
    </form>
  }
  @if (error()) {
    <p class="text-caption-2-regular text-(--app-error-color)" role="alert">{{ error() }}</p>
  }
</div>
