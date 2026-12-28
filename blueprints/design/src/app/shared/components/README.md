# shared/components

Reusable UI components with no business knowledge. They are the generic part of the reference
application, renamed with the `sa-` prefix, and they are yours: edit them freely.

Import them from the barrel, never from a component's folder:

```ts
import { SaButton, SaIcon } from '@shared/components';
```

```html
<sa-button label="Save" icon="Check" (onClick)="save()" />
```

Each folder holds one component with its template, stylesheet and spec. A component can import the
ones it needs (`sa-button` draws its icon with `sa-icon`), so a folder you delete may be used by another
one. The stylesheets that do not belong to one component (`src/styles/components`) are imported from
`styles.css`, which only imports those of the components that exist.

A component that one feature alone uses stays in that feature (`sa generate component <name> --feature
<feature>`); `sa generate component <name> --shared` creates one here and exports it from the barrel.

## What this project has

The list below is rewritten every time components are added (`sa add components`); write your own notes
outside of it.

<!-- as:generated -->

- `sa-avatar`: Image or initials, with the presence dot (online, away, busy, invisible) when asked.
- `sa-button`: Button with severities, sizes, an icon, a loading state, links and a ripple.
- `sa-chip`: A short value enclosed in a pill of its colour, with an optional icon.
- `sa-carousel`: Carousel of images or cards, with autoplay and its progress, dragging and a full screen view.
- `sa-checkbox`: Checkbox with an indeterminate state.
- `sa-datepicker`: Date picker with a range limit and optional time.
- `sa-divider`: Horizontal or vertical separator, with optional content.
- `sa-drawer`: Panel that slides in from an edge of the screen.
- `sa-icon`: Draws a Lucide icon, or an SVG registered in core/common/icons, by name.
- `sa-image-upload`: Square thumbnail that is the button to upload or change an image.
- `sa-input`: Text field with a label, icon, validation message and variants such as tags or phone.
- `sa-media-preview`: Viewer for images, video, audio and documents in a modal.
- `sa-modal`: Modal dialog with a header, footer and variants.
- `sa-paginator`: Which records are shown, the page buttons and the page size; used by `sa-table` and by long lists.
- `sa-popover`: Floating panel or action menu, with a trigger and sub-panel anchors.
- `sa-preview`: Image upload with a preview and a remove action.
- `sa-reorder-list`: List whose items are reordered by dragging.
- `sa-search`: Search field that can collapse to a button.
- `sa-section-nav`: Vertical list of sections for settings-like pages.
- `sa-select`: Dropdown with search, multiple selection, avatars and presence in its options.
- `sa-selectable-item`: Selectable list row with a title, subtitle and accent colour.
- `sa-site-header`: Header of a public site: brand, links and actions, fixed or turning into a pill on scroll.
- `sa-skeleton`: Loading placeholders for text, avatars and lists.
- `sa-table`: Data table with paging, lazy loading, loading skeletons, expandable rows and templates.
- `sa-tabs`: Tab bar with variants, sizes, avatars and tooltips.
- `sa-textarea`: Multi-line field with the label, icon and validation of the input and auto-resize.
- `sa-theme-color-picker`: Picker for the primary and the surface colour of the theme.
- `sa-timeline`: Milestones in order on a line, stacked or alternating on both sides of it.
- `sa-toast`: Notification toasts, queued by the AlertService in shared/services.
- `sa-toggle`: On/off switch.
- `sa-tooltip`: Tooltip directive for any element.
- `sa-weekly-schedule`: Editor of the opening hours of each day of the week.

<!-- /as:generated -->

## Added in this project

- `sa-conversation-card` and `sa-thread-find`: pieces of Conversaciones and Buzón. The ones that know the business (the
  composer and the contact panel) are in `shared/inbox`.
- `palette-editor`: the colours of a palette, each one on or off, and the form to add another.
- `sa-page-hero` and `sa-kpi-grid`: the header and the figures of an admin screen.
- `sa-donut`: ring chart.
- `sa-skeleton-region`: loading state drawn over the real layout.
