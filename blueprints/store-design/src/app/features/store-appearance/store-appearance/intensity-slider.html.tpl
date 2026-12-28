<div class="flex flex-col gap-1 px-1">
  <span class="flex items-center justify-between text-caption-2-regular text-(--app-text-subtle)">
    <span>Intensidad</span>
    <span>{{ value() }} %</span>
  </span>
  <input
    type="range"
    class="intensity-slider"
    [min]="min"
    max="100"
    step="1"
    [value]="value()"
    [style.--fill]="fill() + '%'"
    [attr.aria-label]="label()"
    [attr.aria-valuetext]="value() + ' %'"
    (input)="onInput($event)"
  />
</div>
