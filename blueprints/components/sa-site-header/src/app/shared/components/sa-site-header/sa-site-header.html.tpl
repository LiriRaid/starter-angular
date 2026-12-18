<header class="sa-site-header" [class.sa-site-header-pill]="mode() === 'pill'" [class.is-scrolled]="scrolled()" [class.is-menu-open]="menuOpen()">
  <a class="sa-site-header-brand" [href]="homeHref()" (click)="onNavigate(homeHref(), $event)">
    @let name = brand().trim();
    @if (logoUrl()) {
      <img class="sa-site-header-logo" [src]="logoUrl()" [alt]="name ? '' : 'Inicio'" />
    }
    @if (name || !logoUrl()) {
      <span class="sa-site-header-name">{{ name || 'Inicio' }}</span>
    }
  </a>

  @if (links().length > 0) {
    <nav class="sa-site-header-nav" [attr.aria-label]="ariaLabel()">
      @for (link of links(); track $index) {
        <a class="sa-site-header-link" [href]="link.href" [attr.aria-current]="link.active ? 'page' : null" (click)="onNavigate(link.href, $event)">{{ link.label }}</a>
      }
    </nav>
  }

  <div class="sa-site-header-actions">
    <!-- Lo que se proyecta va primero entre los botones: un buscador que se expande hacia la izquierda. -->
    <ng-content />
    @for (action of actions(); track action.id) {
      <button type="button" class="sa-site-header-action" [attr.aria-label]="action.count ? action.label + ' (' + action.count + ')' : action.label" (click)="actionClick.emit(action)">
        <sa-icon [name]="action.icon" size="18" />
        @if (action.count) {
          <span class="sa-site-header-count" aria-hidden="true">{{ action.count }}</span>
        }
      </button>
    }
    @if (links().length > 0) {
      <button type="button" class="sa-site-header-action sa-site-header-menu-button" [attr.aria-label]="menuOpen() ? 'Cerrar menú' : 'Abrir menú'" [attr.aria-expanded]="menuOpen()" [attr.aria-controls]="menuId" (click)="menuOpen.set(!menuOpen())">
        <sa-icon [name]="menuOpen() ? 'X' : 'Menu'" size="18" />
      </button>
    }
  </div>

  @if (links().length > 0) {
    <nav class="sa-site-header-menu" [id]="menuId" [attr.aria-label]="ariaLabel()" [attr.inert]="menuOpen() ? null : ''">
      @for (link of links(); track $index) {
        <a class="sa-site-header-link" [href]="link.href" [attr.aria-current]="link.active ? 'page' : null" (click)="onNavigate(link.href, $event)">{{ link.label }}</a>
      }
    </nav>
  }
</header>
