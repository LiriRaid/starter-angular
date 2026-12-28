<sa-modal [(visible)]="visible" [title]="title()" titleIcon="ShieldCheck" width="min(30rem, calc(100vw - 2rem))" [draggable]="false" [resizable]="false" [dismissableMask]="false" [closable]="!busy()" showFooter (hide)="cancel()">
  <div class="flex min-w-0 flex-col gap-3">
    <p class="text-caption-1-regular text-(--app-text-color)">Puedes tener hasta 3 a la vez. Elige cuál cerrar para entrar en este equipo.</p>
    <fieldset class="flex flex-col gap-2">
      <legend class="sr-only">Sesión que se cierra</legend>
      @for (open of sessions(); track open.id) {
        <label class="flex cursor-pointer items-center gap-3 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-3 text-(--app-text-color) has-checked:border-(--sa-primary-color) has-checked:ring-1 has-checked:ring-(--sa-primary-color)">
          <input type="radio" name="takeover-session" class="size-4 shrink-0 accent-(--sa-primary-color)" [value]="open.id" [checked]="chosen() === open.id" [disabled]="busy()" (change)="chosen.set(open.id)" />
          <sa-icon [name]="open.mobile ? 'Smartphone' : 'Monitor'" size="22" />
          <span class="min-w-0 flex-1">
            <span class="block text-body-2-bold wrap-break-word">{{ open.device }}</span>
            <span class="block text-caption-1-regular text-(--app-text-muted)">Abierta {{ ago(open.openedAt) }}</span>
          </span>
        </label>
      }
    </fieldset>
    @if (error()) {
      <p class="text-caption-1-regular text-(--app-text-color)" role="alert">{{ error() }}</p>
    }
  </div>
  <div modal-footer class="flex flex-wrap items-center justify-end gap-2">
    <sa-button size="small" variant="outlined" label="Cancelar" [disabled]="busy()" (onClick)="cancel()" />
    <sa-button size="small" label="Cerrar y entrar aquí" [loading]="busy()" [disabled]="!chosen()" (onClick)="accept()" />
  </div>
</sa-modal>
