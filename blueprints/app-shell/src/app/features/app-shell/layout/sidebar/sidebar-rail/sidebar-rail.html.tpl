<aside class="rail" aria-label="Navegación principal">
  <img class="rail-logo" [src]="logo" [alt]="'Logo de ' + brand" width="38" height="38" />

  <nav class="rail-nav" (scroll)="closeSubnav()">
    @for (item of items(); track item.id) {
      <button sa-button
        type="button"
        class="rail-item"
        [class.rail-item--active]="isActive(item)"
        [attr.aria-current]="isActive(item) ? (isFolder(item) ? 'true' : 'page') : null"
        [attr.aria-expanded]="isFolder(item) ? openItemId() === item.id : null"
        (click)="select(item, $event)"
      >
        @if (item.icon) {
          <sa-icon [name]="item.icon" size="22" />
        }
        <span class="rail-label text-caption-3-semibold">{{ item.title }}</span>
        @if (pending.badge(item.id); as count) {
          <span class="nav-count nav-count--mini text-caption-3-regular">{{ count > 99 ? '99+' : count }}</span>
        }
      </button>
    }
  </nav>

  @if (openItem(); as folder) {
    <div
      class="rail-subnav"
      role="group"
      [attr.aria-label]="folder.title"
      [style.top.px]="subnavTop()"
      [style.left.px]="subnavLeft()"
    >
      <strong class="rail-subnav-title text-caption-2-regular">{{ folder.title }}</strong>
      @for (entry of subnavEntries(); track entry.id) {
        @if (entry.link) {
          <button sa-button
            type="button"
            class="rail-subnav-item text-caption-2-semibold"
            [style.padding-left.rem]="0.75 + entry.depth * 0.75"
            [class.rail-subnav-item--active]="
              isActive({ id: entry.id, title: entry.title, link: entry.link })
            "
            (click)="goTo(entry.link)"
          >
            {{ entry.title }}
          </button>
        } @else {
          <span class="rail-subnav-group text-caption-3-bold" [style.padding-left.rem]="0.75 + entry.depth * 0.75">{{
            entry.title
          }}</span>
        }
      }
    </div>
  }
</aside>
