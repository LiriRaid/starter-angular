<div class="store-appearance grid min-w-0 grid-cols-1 gap-6 xl:grid-cols-[minmax(22rem,28rem)_auto_minmax(0,1fr)] xl:gap-2" [style.--store-pane-height.px]="paneHeight()">
  <div class="store-pane flex min-w-0 flex-col gap-4">
    <sa-tabs [tabs]="panels" [active]="panel()" (activeChange)="showPanel($event)" size="compact" ariaLabel="Qué se edita de la tienda" />

    <div class="flex flex-col gap-2" data-page-editor>
      <div class="flex items-end gap-2" data-page-toolbar>
        <sa-select class="min-w-0 flex-1" label="Página que estás editando" [options]="pageOptions()" optionLabel="label" optionValue="value" [searchable]="false" [ngModel]="design.activePageId()" (ngModelChange)="design.selectPage($event)" />
        <sa-button icon="Plus" size="medium" variant="outlined" ariaLabel="Nueva página" saTooltip="Nueva página" tooltipPosition="bottom" [showDelay]="300" (onClick)="openPageEditor()" />
        <sa-button icon="Edit" size="medium" variant="outlined" ariaLabel="Editar página" saTooltip="Editar página" tooltipPosition="bottom" [showDelay]="300" (onClick)="openPageEditor(true)" />
      </div>
      <p class="text-caption-2-regular text-(--app-text-subtle)">Los bloques pertenecen a esta página. El header, el footer y los colores de la tienda son compartidos.</p>
    </div>

    @if (panel() === 'colors') {
      <header class="flex min-w-0 flex-col gap-1">
        <h2 class="text-body-2-bold text-(--app-text-color)">Colores de la tienda</h2>
        <p class="text-caption-1-regular text-(--app-text-muted)">Administra la paleta y elige el color de cada parte de la tienda.</p>
      </header>
      <div class="store-pane-scroll">
        <__PREFIX__-store-colors />
      </div>
    } @else {
      <header class="flex flex-wrap items-start justify-between gap-3">
        <div class="flex min-w-0 flex-col gap-1">
          <h2 class="text-body-2-bold text-(--app-text-color)">Bloques de la página</h2>
          <p class="text-caption-1-regular text-(--app-text-muted)">Agrega secciones, arrástralas por su asa para ordenarlas y ábrelas para cambiar sus ajustes.</p>
        </div>
        @if (design.pageSections().length > 0) {
          <sa-button label="Agregar sección" icon="Plus" iconSize="16" variant="outlined" size="small" (onClick)="openCatalog()" />
        }
      </header>

      <div class="store-pane-scroll">
        @if (design.pageSections().length === 0) {
          <div class="flex flex-col items-center justify-center gap-3 rounded-2xl border border-dashed border-(--app-border-color) bg-(--app-panel-muted-bg) px-6 py-14 text-center">
            <sa-icon name="LayoutGrid" size="40" color="var(--app-text-subtle)" />
            <p class="text-body-2-regular text-(--app-text-muted)">La portada aún no tiene secciones.</p>
            <sa-button label="Agregar la primera" icon="Plus" iconSize="16" variant="outlined" size="small" (onClick)="openCatalog()" />
          </div>
        } @else {
          <div class="flex flex-col gap-4">
            @for (section of design.pageSections(); track section.id) {
              @let open = design.openId() === section.id;
              @let type = typeOf(section);
              @let pinned = !!type?.pinned;
              <div class="store-section-slot relative flex min-w-0" [attr.data-section-id]="section.id" [class.is-dragging]="drag.draggingId() === section.id" [draggable]="drag.armedId() === section.id" (dragstart)="onDragStart(section.id, $event)" (dragover)="pinned || drag.onDragOver(section.id, $event)" (dragleave)="drag.onDragLeave(section.id)" (drop)="onDrop(section.id, $event)" (dragend)="drag.onDragEnd($event)">
                @if (drag.dragOverId() === section.id && drag.draggingId() !== section.id) {
                  <div class="store-section-drop-line" [class.store-section-drop-line--after]="drag.dragOverPosition() === 'after'"></div>
                }

                <article data-drag-ghost class="store-section-card group relative flex w-full flex-col rounded-2xl border border-(--app-border-color) bg-(--app-panel-bg) py-3 pr-3 pl-5" [class.is-hidden]="!section.visible">
                  @if (!pinned) {
                    <button sa-button type="button" class="store-section-grip" (mousedown)="drag.armHandle(section.id, $event)" (mouseup)="drag.disarm($event)" (keydown)="onGripKey(section.id, $event)" aria-keyshortcuts="ArrowUp ArrowDown" [attr.aria-label]="'Reordenar sección ' + summary(section) + ' (flechas arriba y abajo)'" [saTooltip]="'Reordenar sección ' + summary(section) + ' (flechas arriba y abajo)'">
                      <sa-icon name="GripVertical" size="14" />
                    </button>
                  }

                  <div class="flex min-w-0 items-center gap-3">
                    <span class="flex size-9 shrink-0 items-center justify-center rounded-xl bg-(--app-panel-muted-bg) text-(--app-text-primary)">
                      <sa-icon [name]="type?.icon ?? 'LayoutGrid'" size="18" />
                    </span>
                    <div class="flex min-w-0 flex-1 flex-col">
                      <h3 class="truncate text-caption-1-bold text-(--app-text-color)">
                        {{ summary(section) }}
                      </h3>
                      <span class="truncate text-caption-2-regular text-(--app-text-subtle)">{{ type?.pinned === 'top' ? 'Siempre arriba' : type?.pinned === 'bottom' ? 'Siempre abajo' : type?.label }}{{ section.visible ? '' : ' · Oculta' }}</span>
                    </div>

                    <sa-toggle class="flex shrink-0" [checked]="section.visible" [ariaLabel]="'Mostrar ' + summary(section) + ' en la tienda'" (changed)="design.toggleVisible(section.id)" />

                    <div class="store-section-actions flex items-center gap-1">
                      @if (!pinned) {
                        <button sa-button type="button" class="store-section-action" aria-label="Duplicar sección" [disabled]="design.isFull()" (click)="design.duplicate(section.id)" saTooltip="Duplicar sección">
                          <sa-icon name="Copy" size="14" />
                        </button>
                      }
                      @if (section.type !== 'chat') {
                        <button sa-button type="button" class="store-section-action store-section-action--danger" aria-label="Eliminar sección" (click)="design.remove(section.id)" saTooltip="Eliminar sección">
                          <sa-icon name="Trash2" size="14" />
                        </button>
                      }
                    </div>

                    <sa-button variant="text" size="xsmall" [icon]="open ? 'ChevronUp' : 'ChevronDown'" iconSize="18" [ariaLabel]="(open ? 'Cerrar ' : 'Abrir ') + summary(section)" [ariaExpanded]="open" [ariaControls]="'section-body-' + section.id" (onClick)="design.toggleOpen(section.id)" />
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
    <!-- Las pantallas propias de la tienda (no salen de bloques), tal como se ven con este diseño. -->
    <div class="flex flex-wrap items-center gap-1" role="group" aria-label="Pantalla de la tienda">
      <sa-button label="Página" size="xsmall" [variant]="screen() === '' ? undefined : 'outlined'" [ariaPressed]="screen() === ''" (onClick)="screen.set('')" />
      @for (item of screens; track item.id) {
        <sa-button [label]="item.label" size="xsmall" [variant]="screen() === item.id ? undefined : 'outlined'" [ariaPressed]="screen() === item.id" (onClick)="screen.set(item.id)" />
      }
    </div>
    <div class="store-pane-scroll store-preview-stage">
      <div class="store-preview-frame sa-scroll-inset" [style.--app-scrollbar-thumb]="previewScrollbar()" [style.color-scheme]="design.mode()" [style.background-color]="previewBackground()" [class.is-mobile]="device() === 'mobile'">
        <__PREFIX__-store-preview [sections]="design.pageSections()" [show]="screen()" [navigable]="true" [look]="design.look()" [device]="device()" (modeChange)="design.showMode($event)" />
      </div>
    </div>
  </aside>
</div>

<sa-modal [(visible)]="catalogOpen" title="Agregar sección" titleIcon="Plus" width="min(94vw, 120rem)">
  <div class="store-catalog grid min-w-0 grid-cols-1 gap-5 md:grid-cols-[minmax(0,24rem)_minmax(0,1fr)]">
    <div class="store-catalog-list flex min-w-0 flex-col gap-5" (mouseleave)="pointed.set(null)" (focusout)="pointed.set(null)">
      @for (group of catalog; track group.id) {
        <section class="flex flex-col gap-2" [attr.data-section-group]="group.id" [attr.aria-labelledby]="'catalog-group-' + group.id">
          <h3 [id]="'catalog-group-' + group.id" class="text-caption-2-bold tracking-wide text-(--app-text-subtle) uppercase">
            {{ group.label }}
          </h3>
          @for (type of group.types; track type.id) {
            <button sa-button type="button" class="store-section-type flex items-center gap-3 rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-3 text-left" [class.is-previewed]="previewType() === type.id" [class.is-selected]="selected() === type.id" [disabled]="isTaken(type.id)" [attr.data-section-type]="type.id" [attr.aria-pressed]="selected() === type.id" (mouseenter)="pointed.set(type.id)" (focus)="pointed.set(type.id)" (click)="selected.set(type.id)">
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
      <div class="store-catalog-frame sa-scroll-inset" [style.--app-scrollbar-thumb]="previewScrollbar()" [style.color-scheme]="design.mode()" [style.background-color]="previewBackground()">
        <__PREFIX__-store-preview [sections]="previewSections()" [look]="design.look()" (modeChange)="design.showMode($event)" />
      </div>
    </div>
  </div>
</sa-modal>

<sa-modal [(visible)]="pageDialog" [title]="editingPage() ? 'Editar página' : 'Nueva página'" titleIcon="FileText" width="min(94vw, 36rem)">
  <div class="flex flex-col gap-4">
    <sa-input label="Nombre de la página" [value]="pageName()" (valueChange)="pageName.set($event)" />
    <sa-input label="URL (sin /): home, catalog..." [value]="pageSlug()" (valueChange)="pageSlug.set($event)" [readonlyInput]="editingPage() === 'home'" />
    <div class="flex flex-col gap-1">
      <sa-textarea label="Descripción para Google (opcional)" variant="on" [rows]="3" [value]="pageDescription()" (valueChange)="pageDescription.set($event)" />
      <span class="text-caption-2-regular text-(--app-text-subtle)">Es la frase que aparece bajo el título al buscar la página en Google y al compartir su enlace. Hasta {{ maxPageDescription }} caracteres ({{ descriptionLength() }}). Vacía, se usa la descripción general de la tienda.</span>
    </div>
    <p class="text-caption-2-regular text-(--app-text-subtle)">Cambiar el nombre no modifica la URL. Inicio conserva /home. Publica con Guardar cambios.</p>
    @if (pageError()) {
      <p role="alert" class="text-caption-1-regular text-(--app-error-color)">{{ pageError() }}</p>
    }
  </div>
  <div modal-footer class="flex justify-end gap-2">
    <sa-button label="Cancelar" variant="outlined" size="small" icon="X" (onClick)="pageDialog.set(false)" />
    <sa-button label="Guardar página" size="small" icon="Check" (onClick)="savePage()" />
  </div>
</sa-modal>
