/** One line per component of the manifest, for the README of `shared/components` of a project. */
export const COMPONENT_DESCRIPTIONS: Readonly<Record<string, string>> = {
  icon: 'Draws a Lucide icon, or an SVG registered in core/common/icons, by name.',
  button: 'Button with severities, sizes, an icon, a loading state, links and a ripple.',
  input: 'Text field with a label, icon, validation message and variants such as tags or phone.',
  textarea: 'Multi-line field with the label, icon and validation of the input and auto-resize.',
  checkbox: 'Checkbox with an indeterminate state.',
  toggle: 'On/off switch.',
  select: 'Dropdown with search, multiple selection, avatars and presence in its options.',
  avatar: 'Image or initials, with the presence dot (online, away, busy, invisible) when asked.',
  divider: 'Horizontal or vertical separator, with optional content.',
  skeleton: 'Loading placeholders for text, avatars and lists.',
  tooltip: 'Tooltip directive for any element.',
  modal: 'Modal dialog with a header, footer and variants.',
  drawer: 'Panel that slides in from an edge of the screen.',
  toast: 'Notification toasts, queued by the AlertService in shared/services.',
  tabs: 'Tab bar with variants, sizes, avatars and tooltips.',
  popover: 'Floating panel or action menu, with a trigger and sub-panel anchors.',
  table: 'Data table with paging, lazy loading, loading skeletons, expandable rows and templates.',
  search: 'Search field that can collapse to a button.',
  datepicker: 'Date picker with a range limit and optional time.',
  'section-nav': 'Vertical list of sections for settings-like pages.',
  'selectable-item': 'Selectable list row with a title, subtitle and accent colour.',
  'reorder-list': 'List whose items are reordered by dragging.',
  preview: 'Image upload with a preview and a remove action.',
  'image-upload': 'Square thumbnail that is the button to upload or change an image.',
  'media-preview': 'Viewer for images, video, audio and documents in a modal.',
  'theme-color-picker': 'Picker for the primary and the surface colour of the theme.',
  'weekly-schedule': 'Editor of the opening hours of each day of the week.',
  carousel:
    'Carousel of images or cards, with autoplay and its progress, dragging and a full screen view.',
  timeline: 'Milestones in order on a line, stacked or alternating on both sides of it.',
  'site-header':
    'Header of a public site: brand, links and actions, fixed or turning into a pill on scroll.',
  paginator: 'Page numbers with previous and next, the range shown and the rows per page.',
  'skeleton-region':
    'Directive that draws the loading skeleton of a region from its own markup, rows included.',
  'page-hero': 'Title, description and actions at the top of a page.',
  'kpi-grid': 'Grid of figures with an icon, a label and a change, with its loading state.',
  donut: 'Donut chart of segments with their legend.',
  'thread-find': 'Find in a conversation: highlights the matches and steps through them.',
  'conversation-card':
    'Row of a conversation list: contact, preview, time, state and unread count.',
  'contact-panel':
    'Panel of the person in a conversation: waiting time, contact data and orders, in cards to reorder.',
  composer:
    'Editor to reply to a chat or a mail, or write a note: format, mentions, saved replies, emojis and files.',
};
