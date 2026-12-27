<ng-template #userInfoTooltip>
  <div class="flex flex-col gap-0.5 items-start">
    <span class="text-caption-1-bold">{{ userName() }}</span>
    <span class="text-caption-2-regular" style="opacity: 0.7">{{ userRole() }}</span>
  </div>
</ng-template>

<sa-popover #popover [position]="position()" [triggerIcon]="null" triggerVariant="text" triggerStyleClass="um-trigger" triggerAriaLabel="Abrir menú de usuario" [triggerTooltip]="expanded() ? null : userInfoTooltip" triggerTooltipPosition="right" [triggerTooltipDelay]="300">
  <div popover-trigger class="um-card flex items-center gap-3 w-full min-w-0 text-left">
    <sa-avatar class="um-card-avatar" [label]="userInitials()" [imageUrl]="userAvatar()" background="var(--app-sidebar-user-avatar-bg)" color="var(--app-sidebar-user-avatar-text)" textClass="tracking-[0.02em]" [alt]="userName()" mode="presence" [presenceStatus]="statusMenu.status()" dotBackground="var(--app-sidebar-bg)" />

    <div class="um-card-meta flex flex-col gap-[0.05rem] flex-1 min-w-0" [class.um-text-hidden]="!expanded()">
      <p class="um-card-name text-(--app-text-color) text-caption-1-bold overflow-hidden text-ellipsis whitespace-nowrap max-w-full">
        {{ userName() }}
      </p>
      <p class="um-card-email text-(--app-text-subtle) text-caption-2-regular overflow-hidden text-ellipsis whitespace-nowrap max-w-full">
        {{ statusMenu.countdownLabel() ?? userRole() }}
      </p>
    </div>

    <sa-icon class="um-chevron ml-auto text-(--app-text-subtle)" [class.um-chevron--hidden]="!expanded()" [name]="popoverOpen() ? 'ChevronCircleDown' : 'ChevronCircleUp'" size="16" />
  </div>

  <div class="flex flex-col gap-3 w-60 p-3.5">
    <div class="flex items-center gap-3 min-w-0">
      <sa-avatar [label]="userInitials()" [imageUrl]="userAvatar()" background="var(--app-sidebar-user-avatar-bg)" color="var(--app-sidebar-user-avatar-text)" textClass="tracking-[0.02em]" [alt]="userName()" mode="presence" [presenceStatus]="statusMenu.status()" dotBackground="var(--app-overlay-bg)" />

      <div class="flex flex-col gap-[0.05rem] min-w-0">
        <span class="text-body-2-bold text-(--app-text-color) truncate">{{ userName() }}</span>
        <span class="text-caption-2-regular text-(--app-text-subtle) truncate">{{ userEmail() }}</span>
      </div>
    </div>

    <hr class="h-px border-0 bg-(--app-border-color) m-0" aria-hidden="true" />

    <div class="um-status-trigger flex items-center justify-between gap-2 py-1.5 px-2 rounded-lg cursor-pointer" (mouseenter)="statusMenu.onStatusTriggerEnter()" (mouseleave)="statusMenu.onStatusTriggerLeave()">
      <div class="flex items-center gap-2">
        <span class="um-status-badge shrink-0 w-3.5 h-3.5 rounded-full relative flex items-center justify-center" [attr.data-status]="statusMenu.status()" aria-hidden="true">
          @if (statusMenu.statusIcon(statusMenu.status()); as icon) {
            <sa-icon [name]="icon" size="14" />
          }
        </span>
        <span class="text-caption-1-medium text-(--app-text-color)">Estado</span>
      </div>
      <div class="flex items-center gap-1">
        <span class="text-caption-2-regular text-(--app-text-subtle) truncate max-w-22">{{ statusMenu.statusLabel() }}</span>
        <sa-icon name="ChevronRight" size="13" class="text-(--app-text-subtle) shrink-0" />
      </div>
    </div>

    <hr class="h-px border-0 bg-(--app-border-color) m-0" aria-hidden="true" />

    <sa-button [text]="true" size="medium" icon="Smartphone" iconSize="16" label="Mis sesiones" ariaLabel="Mis sesiones" labelClass="text-caption-1-medium" styleClass="w-full um-status-item" (onClick)="openSessions()" />
    <sa-button [text]="true" size="medium" icon="SlidersHorizontal" iconSize="16" label="Preferencias de Diseño" ariaLabel="Preferencias de Diseño" labelClass="text-caption-1-medium" styleClass="w-full um-status-item" (onClick)="openPreferences()" />

    <hr class="h-px border-0 bg-(--app-border-color) m-0" aria-hidden="true" />

    <sa-button variant="text" size="medium" icon="LogOut" severity="danger" iconSize="16" label="Cerrar sesión" ariaLabel="Cerrar sesión" labelClass="text-caption-1-medium" styleClass="w-full justify-start gap-2" [loading]="session.signingOut()" [disabled]="session.signingOut()" (onClick)="signOut()" />
    @if (logoutError()) {
      <p role="alert" class="text-caption-2-regular text-(--app-text-color)">{{ logoutError() }}</p>
    }
    <p class="um-version-label text-[0.6rem] font-medium tracking-[0.04em] text-(--app-text-subtle) text-center opacity-60 pt-0.5">Versión {{ version }}</p>
  </div>
</sa-popover>

<!-- Sub-panels of the status: outside the popover, whose panel is in the top layer, so that position: fixed is relative to the viewport. -->
@if (statusMenu.statusSubPanelPos(); as pos) {
  <div class="um-sub-panel fixed z-9999 min-w-48 p-1" data-popover-sub-panel [style.top.px]="pos.top ?? null" [style.bottom.px]="pos.bottom ?? null" [style.left.px]="pos.left ?? null" [style.right.px]="pos.right ?? null" (mouseenter)="statusMenu.onStatusPanelEnter()" (mouseleave)="statusMenu.onStatusPanelLeave()" (click)="$event.stopPropagation()">
    <div class="um-sub-panel-header pt-1.5 px-2.5 pb-1 text-[0.65rem] font-bold tracking-[0.06em] uppercase text-(--app-text-subtle)">Estado</div>
    <div class="um-sub-panel-options flex flex-col gap-0.5">
      @for (option of statusMenu.statusOptions; track option.id) {
        <button sa-button type="button" class="um-sub-option flex items-center gap-2 w-full py-1.75 px-2.5 rounded-[0.4375rem] text-[0.8125rem] font-medium text-(--app-text-color) bg-transparent border-0 cursor-pointer text-left whitespace-nowrap" [class.um-sub-option--active]="statusMenu.hoveredStatus() === option.id" (mouseenter)="statusMenu.onStatusOptionHover(option.id)" (click)="statusMenu.selectStatusDirect(option.id)">
          <span class="um-status-icon shrink-0 w-3.5 h-3.5 rounded-full relative flex items-center justify-center" [attr.data-status]="option.id">
            @if (statusMenu.statusIcon(option.id); as icon) {
              <sa-icon [name]="icon" size="14" />
            }
          </span>
          <span class="flex-1 text-left">{{ option.label }}</span>
          @if (option.hasDuration) {
            <sa-icon name="ChevronRight" size="12" class="text-(--app-text-subtle) shrink-0" />
          }
        </button>
      }
    </div>
  </div>
}

@if (statusMenu.durationSubPanelPos(); as pos) {
  <div class="um-sub-panel um-sub-panel--duration fixed z-9999 min-w-40 p-1" data-popover-sub-panel [style.top.px]="pos.top ?? null" [style.bottom.px]="pos.bottom ?? null" [style.left.px]="pos.left ?? null" [style.right.px]="pos.right ?? null" (mouseenter)="statusMenu.onDurationPanelEnter()" (mouseleave)="statusMenu.onDurationPanelLeave()" (click)="$event.stopPropagation()">
    <div class="um-sub-panel-header pt-1.5 px-2.5 pb-1 text-[0.65rem] font-bold tracking-[0.06em] uppercase text-(--app-text-subtle)">Volver en</div>
    @for (duration of statusMenu.durationOptions; track duration.label) {
      <button sa-button type="button" class="um-sub-option flex items-center gap-2 w-full py-1.75 px-2.5 rounded-[0.4375rem] text-[0.8125rem] font-medium text-(--app-text-color) bg-transparent border-0 cursor-pointer text-left whitespace-nowrap" (click)="statusMenu.selectWithDuration(duration.minutes)">
        <span class="flex-1 text-left">{{ duration.label }}</span>
      </button>
    }
  </div>
}
