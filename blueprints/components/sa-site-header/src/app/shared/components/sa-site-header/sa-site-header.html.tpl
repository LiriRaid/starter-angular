<header class="sa-site-header" [class.sa-site-header-pill]="mode() === 'pill'" [class.is-scrolled]="scrolled()" [class.is-menu-open]="menuOpen()" [class.actions-in-menu]="actionsInMenu()">
  <div class="sa-site-header-start">
    <a class="sa-site-header-brand" [href]="homeHref()" (click)="onNavigate(homeHref(), $event)">
      @let name = brand().trim();
      @if (logoUrl()) {
        <img class="sa-site-header-logo" width="64" height="64" [src]="logoUrl()" [alt]="name ? '' : 'Inicio'" />
      }
      @if (name || !logoUrl()) {
        <span class="sa-site-header-name">{{ name || 'Inicio' }}</span>
      }
    </a>
  </div>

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
      <span class="sa-site-header-action-wrap" [attr.data-only]="action.only ?? null" [class.mobile-menu-action]="actionsInMenu() && (!mobileMenuActionIds().length || mobileMenuActionIds().includes(action.id))">
        <sa-button styleClass="sa-site-header-action" variant="text" [icon]="action.icon" iconSize="18" [ariaLabel]="action.count ? action.label + ' (' + action.count + ')' : action.label" [saTooltip]="action.count ? action.label + ' (' + action.count + ')' : action.label" tooltipPosition="bottom" [showDelay]="300" (onClick)="actionClick.emit(action)" />
        @if (action.count) {
          <span class="sa-site-header-count text-caption-3-bold" aria-hidden="true">{{ action.count }}</span>
        }
      </span>
    }
    @if (links().length > 0) {
      <sa-button class="sa-site-header-menu-host" styleClass="sa-site-header-action sa-site-header-menu-button" variant="text" [icon]="menuOpen() ? 'X' : 'Menu'" iconSize="18" [ariaLabel]="menuOpen() ? 'Cerrar menú' : 'Abrir menú'" [saTooltip]="menuOpen() ? 'Cerrar menú' : 'Abrir menú'" tooltipPosition="bottom" [showDelay]="300" [ariaExpanded]="menuOpen()" [ariaControls]="menuId" (onClick)="menuOpen.set(!menuOpen())" />
    }
  </div>

  @if (links().length > 0) {
    <nav class="sa-site-header-menu" [id]="menuId" [attr.aria-label]="ariaLabel()" [attr.inert]="menuOpen() ? null : ''">
      @if (actionsInMenu()) {
        <div class="sa-site-header-menu-search"><ng-content select="[site-header-mobile]" /></div>
      }
      @for (link of links(); track $index) {
        <sa-button styleClass="sa-site-header-link" variant="text" [href]="link.href" [label]="link.label" [ariaCurrent]="link.active ? 'page' : null" (onClick)="onNavigate(link.href, $event)" />
      }
      @if (actionsInMenu()) {
        <div class="sa-site-header-mobile-tools">
          <div class="sa-site-header-menu-actions">
            @for (action of actions(); track action.id) {
              @if (!mobileMenuActionIds().length || mobileMenuActionIds().includes(action.id)) {
                <sa-button variant="text" styleClass="sa-site-header-menu-action" [attr.data-only]="action.only ?? null" [icon]="action.icon" iconSize="18" [label]="action.label" (onClick)="onMenuAction(action)" />
              }
            }
          </div>
        </div>
      }
    </nav>
  }
</header>
