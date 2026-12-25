<sa-modal [(visible)]="visible" [title]="title()" titleIcon="ShieldCheck" width="min(30rem, calc(100vw - 2rem))" [draggable]="false" [resizable]="false" [dismissableMask]="false" [closable]="!busy()" showFooter (hide)="cancel()">
  <div class="flex min-w-0 flex-col gap-3">
    <ul class="flex flex-col gap-2">
      @for (open of sessions(); track $index) {
        <li class="flex items-center gap-3 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-3 text-(--app-text-color)">
          <sa-icon [name]="open.mobile ? 'Smartphone' : 'Monitor'" size="22" />
          <div class="min-w-0">
            <p class="text-body-2-bold">{{ open.device }}</p>
            <p class="text-caption-1-regular text-(--app-text-muted)">Abierta {{ ago(open.openedAt) }}</p>
          </div>
        </li>
      }
    </ul>
    <p class="text-caption-1-regular text-(--app-text-color)">Solo puedes tener una sesión a la vez. Si continúas, se cerrará allá y entrarás aquí.</p>
    @if (error()) {
      <p class="text-caption-1-regular text-(--app-text-color)" role="alert">{{ error() }}</p>
    }
  </div>
  <div modal-footer class="flex flex-wrap items-center justify-end gap-2">
    <sa-button size="small" variant="outlined" label="Cancelar" [disabled]="busy()" (onClick)="cancel()" />
    <sa-button size="small" label="Cerrar y entrar aquí" [loading]="busy()" (onClick)="accept()" />
  </div>
</sa-modal>
