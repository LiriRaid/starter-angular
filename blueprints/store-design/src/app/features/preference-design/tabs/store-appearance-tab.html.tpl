<div class="store-appearance grid min-w-0 grid-cols-1 gap-6 xl:grid-cols-[minmax(22rem,28rem)_auto_minmax(0,1fr)] xl:gap-2" [style.--store-pane-height.px]="paneHeight()">
  <div class="store-pane flex min-w-0 flex-col gap-4">
    <sa-tabs [tabs]="panels" [active]="panel()" (activeChange)="showPanel($event)" size="compact" ariaLabel="Qué se edita de la tienda" />

    @if (panel() === 'colors') {
      <header class="flex min-w-0 flex-col gap-1">
        <h2 class="text-body-2-bold text-(--app-text-color)">Colores de la tienda</h2>
        <p class="text-caption-1-regular text-(--app-text-muted)">Cada parte lleva un color de la paleta. Los colores se agregan, se apagan y se borran en la pestaña Tema.</p>
      </header>
      <div class="store-pane-scroll">
        <__PREFIX__-store-colors />
      </div>
    } @else {
      <header class="flex flex-wrap items-start justify-between gap-3">
        <div class="flex min-w-0 flex-col gap-1">
          <h2 class="text-body-2-bold text-(--app-text-color)">Secciones de la portada</h2>
          <p class="text-caption-1-regular text-(--app-text-muted)">Agrega secciones, arrástralas por su asa para ordenarlas y ábrelas para cambiar sus ajustes.</p>
        </div>
        @if (design.sections().length > 0) {
          <sa-button label="Agregar sección" icon="Plus" iconSize="16" variant="outlined" size="small" (onClick)="openCatalog()" />
        }
      </header>

      <div class="store-pane-scroll">
        @if (design.sections().length === 0) {
          <div class="flex flex-col items-center justify-center gap-3 rounded-2xl border border-dashed border-(--app-border-color) bg-(--app-panel-muted-bg) px-6 py-14 text-center">
            <sa-icon name="LayoutGrid" size="40" color="var(--app-text-subtle)" />
            <p class="text-body-2-regular text-(--app-text-muted)">La portada aún no tiene secciones.</p>
            <sa-button label="Agregar la primera" icon="Plus" iconSize="16" variant="outlined" size="small" (onClick)="openCatalog()" />
          </div>
        } @else {
          <div class="flex flex-col gap-4">
            @for (section of design.sections(); track section.id) {
              @let open = design.openId() === section.id;
              @let type = typeOf(section);
              @let pinned = type?.pinned === true;
              <div
                class="store-section-slot relative flex min-w-0"
                [attr.data-section-id]="section.id"
                [class.is-dragging]="drag.draggingId() === section.id"
                [draggable]="drag.armedId() === section.id"
                (dragstart)="onDragStart(section.id, $event)"
                (dragover)="pinned || drag.onDragOver(section.id, $event)"
                (dragleave)="drag.onDragLeave(section.id)"
                (drop)="onDrop(section.id, $event)"
                (dragend)="drag.onDragEnd($event)"
              >
                @if (drag.dragOverId() === section.id && drag.draggingId() !== section.id) {
                  <div class="store-section-drop-line" [class.store-section-drop-line--after]="drag.dragOverPosition() === 'after'"></div>
                }

                <article data-drag-ghost class="store-section-card group relative flex w-full flex-col rounded-2xl border border-(--app-border-color) bg-(--app-panel-bg) py-3 pr-3 pl-5" [class.is-hidden]="!section.visible">
                  @if (!pinned) {
                    <button type="button" class="store-section-grip" (mousedown)="drag.armHandle(section.id, $event)" (mouseup)="drag.disarm($event)" (keydown)="onGripKey(section.id, $event)" aria-keyshortcuts="ArrowUp ArrowDown" [attr.aria-label]="'Reordenar sección ' + summary(section) + ' (flechas arriba y abajo)'">
                      <sa-icon name="GripVertical" size="14" />
                    </button>
                  }

                  <div class="flex min-w-0 items-center gap-3">
                    <span class="flex size-9 shrink-0 items-center justify-center rounded-xl bg-(--app-panel-muted-bg) text-(--app-text-primary)">
                      <sa-icon [name]="type?.icon ?? 'LayoutGrid'" size="18" />
                    </span>
                    <div class="flex min-w-0 flex-1 flex-col">
                      <h3 class="truncate text-caption-1-bold text-(--app-text-color)">{{ summary(section) }}</h3>
                      <span class="truncate text-caption-2-regular text-(--app-text-subtle)">{{ pinned ? 'Siempre arriba' : type?.label }}{{ section.visible ? '' : ' · Oculta' }}</span>
                    </div>

                    <sa-toggle class="flex shrink-0" [checked]="section.visible" [ariaLabel]="'Mostrar ' + summary(section) + ' en la tienda'" (changed)="design.toggleVisible(section.id)" />

                    <div class="store-section-actions flex items-center gap-1">
                      @if (!pinned) {
                        <button type="button" class="store-section-action" aria-label="Duplicar sección" [disabled]="design.isFull()" (click)="design.duplicate(section.id)">
                          <sa-icon name="Copy" size="14" />
                        </button>
                      }
                      <button type="button" class="store-section-action store-section-action--danger" aria-label="Eliminar sección" (click)="design.remove(section.id)">
                        <sa-icon name="Trash2" size="14" />
                      </button>
                    </div>

                    <sa-button
                      variant="text"
                      size="xsmall"
                      [icon]="open ? 'ChevronUp' : 'ChevronDown'"
                      iconSize="18"
                      [ariaLabel]="(open ? 'Cerrar ' : 'Abrir ') + summary(section)"
                      [ariaExpanded]="open"
                      [ariaControls]="'section-body-' + section.id"
                      (onClick)="design.toggleOpen(section.id)"
                    />
                  </div>

                  <div class="sa-collapse-grid" [class.is-collapsed]="!open" [attr.inert]="open ? null : ''">
                    <div>
                      <div [id]="'section-body-' + section.id" class="mt-3 border-t border-(--app-border-color) pt-4">
                        <__PREFIX__-section-fields [section]="section" />
                      </div>
                    </div>
                  </div>
                </article>
              </div>
            }
          </div>
        }
      </div>
    }
  </div>

  <div class="hidden xl:flex">
    <sa-divider layout="vertical" />
  </div>

  <aside class="store-pane flex min-w-0 flex-col gap-3">
    <div class="flex flex-wrap items-center justify-between gap-2">
      <span class="flex items-center gap-1.5 text-caption-1-bold text-(--app-text-color)">
        <sa-icon name="Eye" size="14" color="var(--app-text-subtle)" />
        Vista previa de la tienda
      </span>
      <div class="flex items-center gap-1" role="group" aria-label="Tamaño de la vista previa">
        <sa-button label="Escritorio" icon="Monitor" iconSize="14" size="xsmall" [variant]="device() === 'desktop' ? undefined : 'text'" [ariaPressed]="device() === 'desktop'" (onClick)="device.set('desktop')" />
        <sa-button label="Móvil" icon="Smartphone" iconSize="14" size="xsmall" [variant]="device() === 'mobile' ? undefined : 'text'" [ariaPressed]="device() === 'mobile'" (onClick)="device.set('mobile')" />
      </div>
    </div>
    <div class="store-pane-scroll store-preview-stage">
      <div class="store-preview-frame sa-scroll-inset" [class.is-mobile]="device() === 'mobile'">
        <__PREFIX__-store-preview [sections]="design.sections()" [mobile]="device() === 'mobile'" [look]="design.look()" (modeChange)="design.showMode($event)" />
      </div>
    </div>
  </aside>
</div>

<sa-modal [(visible)]="catalogOpen" title="Agregar sección" titleIcon="Plus" width="min(94vw, 120rem)">
  <div class="store-catalog grid min-w-0 grid-cols-1 gap-5 md:grid-cols-[minmax(0,24rem)_minmax(0,1fr)]">
    <div class="store-catalog-list flex min-w-0 flex-col gap-5" (mouseleave)="pointed.set(null)" (focusout)="pointed.set(null)">
      @for (group of catalog; track group.id) {
        <section class="flex flex-col gap-2" [attr.data-section-group]="group.id" [attr.aria-labelledby]="'catalog-group-' + group.id">
          <h3 [id]="'catalog-group-' + group.id" class="text-caption-2-bold tracking-wide text-(--app-text-subtle) uppercase">{{ group.label }}</h3>
          @for (type of group.types; track type.id) {
            <button
              type="button"
              class="store-section-type flex items-center gap-3 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-3 text-left"
              [class.is-previewed]="previewType() === type.id"
              [class.is-selected]="selected() === type.id"
              [disabled]="isTaken(type.id)"
              [attr.data-section-type]="type.id"
              [attr.aria-pressed]="selected() === type.id"
              (mouseenter)="pointed.set(type.id)"
              (focus)="pointed.set(type.id)"
              (click)="selected.set(type.id)"
            >
              <span class="flex size-9 shrink-0 items-center justify-center rounded-xl bg-(--app-panel-muted-bg) text-(--app-text-primary)">
                <sa-icon [name]="type.icon" size="18" />
              </span>
              <span class="flex min-w-0 flex-1 flex-col gap-0.5">
                <span class="text-caption-1-bold text-(--app-text-color)">{{ type.label }}</span>
                <span class="text-caption-2-regular text-(--app-text-muted)">{{ isTaken(type.id) ? 'Ya está en la portada.' : type.description }}</span>
              </span>
              @if (selected() === type.id) {
                <sa-icon class="shrink-0" name="CheckCircle" size="20" color="var(--app-text-primary)" data-selected-check />
              }
            </button>
          }
        </section>
      }
    </div>

    <div class="store-catalog-preview flex min-w-0 flex-col gap-3" data-catalog-preview aria-live="polite">
      @if (previewed(); as type) {
        <div class="flex items-center justify-between gap-3">
          <span class="flex items-center gap-1.5 text-caption-1-bold text-(--app-text-color)">
            <sa-icon name="Eye" size="14" color="var(--app-text-subtle)" />
            {{ type.label }}
          </span>
          <sa-button label="Agregar" icon="Plus" iconSize="16" size="small" [disabled]="!selected() || design.isFull()" (onClick)="addSelected()" />
        </div>
      }
      @if (design.isFull()) {
        <p class="text-caption-2-regular text-(--app-text-muted)" role="status">La portada ya tiene {{ maxSections }} secciones, el máximo. Elimina una para agregar otra.</p>
      }
      <div class="store-catalog-frame sa-scroll-inset">
        <__PREFIX__-store-preview [sections]="previewSections()" [look]="design.look()" (modeChange)="design.showMode($event)" />
      </div>
    </div>
  </div>
</sa-modal>
