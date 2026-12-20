@if (designPreferences.layoutTraits().compact) {
  <section class="settings settings-compact flex flex-col gap-6">
    <header>
      <h1 class="text-body-1-bold text-(--app-text-color)">Settings</h1>
      <p class="text-caption-1-regular text-(--app-text-subtle)">
        Select a section to configure the application.
      </p>
    </header>

    <div class="settings-compact__body">
      <nav
        class="settings-compact__nav flex flex-col gap-1 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-2"
        aria-label="Settings sections"
      >
        <a
          class="rounded-lg px-3 py-3 text-(--app-text-color) no-underline hover:bg-(--app-panel-muted-bg) focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-(--sa-primary-color)"
          routerLink="/settings/general"
          routerLinkActive="is-active"
          ariaCurrentWhenActive="page"
          >General</a
        >
        <a
          class="rounded-lg px-3 py-3 text-(--app-text-color) no-underline hover:bg-(--app-panel-muted-bg) focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-(--sa-primary-color)"
          routerLink="/settings/notifications"
          routerLinkActive="is-active"
          ariaCurrentWhenActive="page"
          >Notifications</a
        >
      </nav>
      <div
        class="settings-compact__content min-w-0 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-4"
      >
        <router-outlet />
      </div>
    </div>
  </section>
} @else {
  <section class="settings flex flex-col gap-6">
    <header>
      <h1 class="text-body-1-bold text-(--app-text-color)">Settings</h1>
      <p class="text-caption-1-regular text-(--app-text-subtle)">
        Sample sections: use the sidebar to move between them.
      </p>
    </header>

    <router-outlet />
  </section>
}
