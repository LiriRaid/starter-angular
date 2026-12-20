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
        <sa-button styleClass="sa-site-header-link" variant="text" [href]="link.href" [label]="link.label" [ariaCurrent]="link.active ? 'page' : null" (onClick)="onNavigate(link.href, $event)" />
      }
    </nav>
  }

  <div class="sa-site-header-actions">
    <!-- Lo que se proyecta va primero entre los botones: un buscador que se expande hacia la izquierda. -->
    <ng-content />
    @for (action of actions(); track action.id) {
      <span class="sa-site-header-action-wrap">
        <sa-button styleClass="sa-site-header-action" variant="text" [icon]="action.icon" iconSize="18" [ariaLabel]="action.count ? action.label + ' (' + action.count + ')' : action.label" (onClick)="actionClick.emit(action)" />
        @if (action.count) {
          <span class="sa-site-header-count" aria-hidden="true">{{ action.count }}</span>
        }
      </span>
    }
    @if (links().length > 0) {
      <sa-button class="sa-site-header-menu-host" styleClass="sa-site-header-action sa-site-header-menu-button" variant="text" [icon]="menuOpen() ? 'X' : 'Menu'" iconSize="18" [ariaLabel]="menuOpen() ? 'Cerrar menú' : 'Abrir menú'" [ariaExpanded]="menuOpen()" [ariaControls]="menuId" (onClick)="menuOpen.set(!menuOpen())" />
    }
  </div>

  @if (links().length > 0) {
    <nav class="sa-site-header-menu" [id]="menuId" [attr.aria-label]="ariaLabel()" [attr.inert]="menuOpen() ? null : ''">
      @for (link of links(); track $index) {
        <sa-button styleClass="sa-site-header-link" variant="text" [href]="link.href" [label]="link.label" [ariaCurrent]="link.active ? 'page' : null" (onClick)="onNavigate(link.href, $event)" />
      }
    </nav>
  }
</header>
