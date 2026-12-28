@if (renderCollapsed()) {
  <sa-button
    icon="Search"
    iconSize="18"
    size="medium"
    variant="outlined"
    ariaLabel="Buscar"
    saTooltip="Buscar"
    tooltipPosition="bottom"
    [showDelay]="300"
    styleClass="sa-search-btn"
    (onClick)="onCollapsedClick()"
  />
} @else if (mode() === 'chat') {
  <div class="sa-search-chat-input w-full" [class]="inputClass()">
    <sa-button
      icon="ArrowLeft"
      iconSize="18"
      size="xsmall"
      text
      ariaLabel="Cerrar búsqueda"
      styleClass="sa-search-back-btn !rounded-full !border-0 hover:!bg-transparent [color:var(--app-text-subtle)] dark:[color:var(--app-text-color)] hover:[color:var(--app-text-primary)]"
      (onClick)="backClick.emit()"
    />
    <input
      class="sa-search-chat-field text-caption-1-medium"
      [placeholder]="placeholder()"
      [formControl]="control()"
      (keyup)="onKeyup($event)"
    />
  </div>
} @else {
  <sa-input
    lucideIcon="Search"
    [iconSize]="18"
    iconPosition="left"
    [placeholder]="placeholder()"
    [formControl]="control()"
    class="w-full"
    [inputClass]="inputClass()"
    (keyup)="onKeyup($event)"
  />
}

@if (showPanel()) {
  <!-- mousedown sin foco: el clic en un resultado no saca el foco del campo ni cierra el popover antes del click. -->
  <div
    class="sa-search-panel"
    animate.enter="sa-search-panel--enter"
    animate.leave="sa-search-panel--leave"
    (mousedown)="$event.preventDefault()"
  >
    @if (results().length) {
      <ul
        role="listbox"
        class="sa-search-results"
        [id]="listboxId"
        [attr.aria-label]="resultsLabel()"
      >
        @for (result of results(); track result.id; let index = $index) {
          <li
            role="option"
            class="sa-search-option"
            [id]="optionId(index)"
            [attr.aria-selected]="index === activeIndex()"
            [class.sa-search-option--active]="index === activeIndex()"
            (mouseenter)="activeIndex.set(index)"
            (click)="select(result)"
          >
            @if (result.image) {
              <img class="sa-search-option-image" [src]="result.image" alt="" loading="lazy" />
            } @else if (result.icon) {
              <sa-icon class="sa-search-option-icon" [name]="result.icon" size="16" />
            }
            <span class="sa-search-option-text">
              <span class="sa-search-option-title text-caption-1-semibold">{{ result.title }}</span>
              @if (result.subtitle) {
                <span class="sa-search-option-subtitle text-caption-2-regular">{{
                  result.subtitle
                }}</span>
              }
            </span>
          </li>
        }
      </ul>
    } @else {
      <p class="sa-search-status text-caption-2-regular" role="status">
        {{ loading() ? 'Buscando…' : 'Sin resultados' }}
      </p>
    }
  </div>
}
