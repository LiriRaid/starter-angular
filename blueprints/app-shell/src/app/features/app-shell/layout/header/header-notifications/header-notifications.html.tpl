<div class="bell">
  <sa-popover position="bottom" triggerIcon="Bell" triggerIconSize="20" triggerVariant="outlined" triggerSize="medium" triggerStyleClass="header-theme-btn" [triggerAriaLabel]="pending.total() ? 'Avisos, ' + pending.total() + ' pendientes' : 'Avisos'" triggerTooltip="Avisos">
    <div class="bell-panel">
      <header class="flex items-center justify-between gap-3 px-4 py-3">
        <h2 class="text-body-2-bold text-(--app-text-color)">Avisos</h2>
        <span class="text-caption-2-regular text-(--app-text-subtle)">{{ pending.orders() + pending.messages() + pending.chats() }} pendientes</span>
      </header>
      <ul class="bell-list">
        @for (item of pending.history(); track item.kind + item.key + item.title + item.at) {
          <li>
            <button type="button" class="bell-item" (click)="go(item)">
              @if (item.kind === 'like' && item.image) {
                <img class="size-8 shrink-0 rounded-lg object-cover" [src]="item.image" alt="" />
              } @else {
              <span class="bell-item-icon" [class.bell-item-icon--order]="item.kind === 'order'" aria-hidden="true"><sa-icon [name]="item.kind === 'order' ? 'Receipt' : item.kind === 'chat' ? 'MessagesSquare' : item.kind === 'mention' || item.kind === 'mail-mention' ? 'AtSign' : 'Mail'" size="16" /></span>
              }
              <span class="flex min-w-0 flex-1 flex-col text-left">
                <span class="truncate text-caption-1-bold text-(--app-text-color)">{{ item.title }}</span>
                <span class="truncate text-caption-2-regular text-(--app-text-muted)">{{ item.detail }}</span>
              </span>
              @if (item.kind === 'like') {
                <span class="flex shrink-0 items-center gap-1 text-caption-2-bold text-(--app-text-color)" data-likes [attr.aria-label]="item.likes + ' me gusta'"><sa-icon class="text-rose-500" name="Heart" size="14" filled />{{ item.likes }}</span>
              }
              <span class="shrink-0 text-caption-2-regular text-(--app-text-subtle)">{{ item.at | date: 'd/M HH:mm' }}</span>
            </button>
          </li>
        } @empty {
          <li class="flex flex-col items-center gap-2 px-4 py-8 text-(--app-text-subtle)">
            <sa-icon name="Bell" size="22" />
            <span class="text-caption-1-regular">Sin avisos esta semana.</span>
          </li>
        }
      </ul>
      <a class="bell-all text-caption-2-semibold" routerLink="/notifications" (click)="close()">Ver todas las notificaciones</a>
    </div>
  </sa-popover>
  @if (pending.total(); as count) {
    <span class="bell-count text-caption-3-bold" aria-hidden="true">{{ count > 99 ? '99+' : count }}</span>
  }
</div>
