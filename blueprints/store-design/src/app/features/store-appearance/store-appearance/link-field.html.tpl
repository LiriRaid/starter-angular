<div class="flex flex-col gap-2">
  <sa-select
    [inputId]="inputId()"
    [label]="label()"
    variant="on"
    [options]="options()"
    optionLabel="label"
    optionValue="value"
    [searchable]="false"
    [preferBelow]="true"
    [ngModel]="selected()"
    (ngModelChange)="choose($event)"
  />
  @if (custom()) {
    <sa-input [inputId]="inputId() + '-address'" label="Dirección" placeholder="https://… o #ancla" variant="on" [value]="value()" (valueChange)="write($event)" />
  }
  @if (hint()) {
    <p class="text-caption-2-regular text-(--app-text-subtle)">{{ hint() }}</p>
  }
</div>
