<ol
  class="sa-timeline"
  [class.sa-timeline-stacked]="layout() === 'stacked'"
  [class.sa-timeline-alternating]="layout() === 'alternating'"
  [attr.aria-label]="ariaLabel() ?? null"
>
  @for (item of items(); track $index; let odd = $odd; let index = $index) {
    <li class="sa-timeline-item" [class.is-end]="odd">
      <span class="sa-timeline-dot" aria-hidden="true"></span>
      <div class="sa-timeline-content">
        @if (item.label) {
          <span class="sa-timeline-label text-caption-2-semibold">{{ item.label }}</span>
        }
        <h3 class="sa-timeline-title">{{ item.title }}</h3>
        @if (item.body) {
          <p class="sa-timeline-body">{{ item.body }}</p>
        }
        @if (item.imageUrl) {
          @if (imageTemplate(); as image) {
            <ng-container
              [ngTemplateOutlet]="image"
              [ngTemplateOutletContext]="{ $implicit: item, index: index }"
            />
          } @else {
            <img
              class="sa-timeline-image"
              [src]="item.imageUrl"
              [alt]="item.imageAlt ?? ''"
              loading="lazy"
            />
          }
        }
      </div>
    </li>
  }
</ol>
