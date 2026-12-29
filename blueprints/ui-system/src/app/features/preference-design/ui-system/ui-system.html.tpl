<section class="flex flex-col gap-4 border-t border-(--app-border-color) pt-4" aria-label="UI System">
  <header class="flex flex-wrap items-end justify-between gap-3">
    <div>
      <h3 class="text-body-2-bold text-(--app-text-color)">UI System</h3>
      <p class="text-caption-2-regular text-(--app-text-subtle)">Los componentes instalados con todas sus variantes, su código y los tokens que los cambian. Pulsa el nombre de una variante para ver su código; mueve los tokens arriba y mira cómo responden. En «Por defecto» eliges cómo se comporta cada componente en toda la aplicación.</p>
    </div>
    <input type="search" class="w-56 rounded-lg border border-(--app-border-color) bg-(--app-panel-bg) px-3 py-1.5 text-caption-1-medium text-(--app-text-color)" placeholder="Buscar componente" aria-label="Buscar componente" [value]="query()" (input)="query.set($any($event.target).value)" />
  </header>

  @for (entry of filtered(); track entry.id) {
    <article class="flex flex-col gap-3 rounded-xl border border-(--app-border-color) p-4" [attr.data-component]="entry.id">
      <header class="flex items-start justify-between gap-3">
        <div class="min-w-0">
          <h4 class="text-caption-1-bold text-(--app-text-color)">{{ entry.label }}</h4>
          <code class="text-caption-2-regular text-(--app-text-subtle)">{{ entry.selector }}</code>
        </div>
        <sa-toggle [checked]="isShown(entry.id)" (changed)="setShown(entry.id, $event)" [ariaLabel]="'Mostrar la vista previa de ' + entry.label" />
      </header>

      <p class="text-caption-2-regular text-(--app-text-subtle)">{{ entry.description }}</p>

      <p class="flex flex-wrap items-center gap-1.5 text-caption-2-regular text-(--app-text-subtle)">
        <span>Cambia con:</span>
        @for (token of entry.affects; track token) {
          <span data-token class="rounded-full border border-(--app-border-color) bg-(--app-control-surface-bg) px-2 py-0.5 text-caption-2-semibold text-(--app-badge-soft-text)">{{ token }}</span>
        } @empty {
          <span>ningún token</span>
        }
      </p>

      <div class="sa-collapse-grid grid-cols-[minmax(0,1fr)]" data-preview [class.is-collapsed]="!isShown(entry.id)" [attr.inert]="isShown(entry.id) ? null : ''">
        <div class="flex flex-col gap-3">
          @if (entry.bySection) {
            <div class="flex flex-wrap items-center gap-2" role="group" aria-label="Secciones">
              @for (group of groupsOf(entry); track group.name) {
                <button sa-button type="button" data-section-chip class="rounded-full border bg-(--app-control-surface-bg) px-2.5 py-1 text-caption-2-semibold transition-colors" [class]="isSection(entry, group.name) ? 'border-(--app-badge-soft-text) text-(--app-badge-soft-text)' : 'border-(--app-border-color) text-(--app-text-subtle) hover:text-(--app-text-color)'" [attr.aria-pressed]="isSection(entry, group.name)" (click)="setSection(entry, group.name)">{{ group.name }}</button>
              }
            </div>
          }
          <div class="flex flex-col gap-4 rounded-lg border border-dashed border-(--app-border-color) bg-(--app-panel-muted-bg) p-4" [class]="entry.bySection ? (entry.boxMinHeight ?? 'min-h-48') + ' justify-center' : ''">
            @if (entry.noPreview) {
              <p class="text-caption-2-regular text-(--app-text-subtle)">Este componente todavía no tiene vista previa en el catálogo: aquí están su selector y cómo se usa.</p>
            } @else {
              @for (group of groupsShown(entry); track group.name) {
                <section data-group class="flex flex-col gap-2" [attr.aria-label]="group.name">
                  @if (!entry.bySection) {
                    <h5 class="text-caption-2-semibold text-(--app-text-subtle)">{{ group.name }}</h5>
                  }
                  <div class="flex flex-wrap items-end" [class]="entry.bySection ? 'justify-center gap-8' : 'gap-5'">
                    @for (item of group.variants; track item.id) {
                      <figure class="m-0 flex max-w-full flex-col items-start gap-1.5" [attr.data-variant]="item.id">
                        <div [class]="item.boxClass ?? entry.previewClass ?? ''">
                          @switch (entry.id) {
                            <!-- uis:begin(input) -->
                            @case ('input') {
                              @if (item.inputs['type'] === 'password') {
                                <sa-input [label]="$any(item.inputs['label'])" [variant]="$any(item.inputs['variant'] ?? 'on')" [type]="isPasswordShown(item) ? 'text' : 'password'" [lucideIcon]="isPasswordShown(item) ? 'EyeOff' : 'Eye'" iconPosition="right" [iconClickable]="true" (iconClick)="togglePassword(item)" />
                              } @else {
                                <ng-container *ngComponentOutlet="outlets[entry.id]; inputs: item.inputs" />
                              }
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(skeleton-region) -->
                            @case ('skeleton-region') {
                              @switch (item.id) {
                                @case ('reveal') {
                                  <div class="flex flex-col gap-4">
                                    <div class="flex items-center gap-3 text-caption-1-regular" [saSkeletonRegion]="skeletonLoading()">
                                      <span class="flex size-12 shrink-0 items-center justify-center rounded-xl bg-(--sa-primary-color) text-body-2-bold text-(--sa-primary-contrast-color)" data-sk-dynamic data-sk-box>{{ 'AL' }}</span>
                                      <div class="flex min-w-0 flex-1 flex-col gap-1">
                                        <p class="text-body-2-bold"><span data-sk-dynamic>Ana López</span></p>
                                        <p><span data-sk-dynamic>ana.lopez@ejemplo.com</span></p>
                                      </div>
                                      <span class="rounded-full bg-(--app-badge-soft-bg) px-2.5 py-1 text-caption-2-semibold text-(--app-badge-soft-text)" data-sk-dynamic data-sk-box="pill">Activa</span>
                                    </div>
                                    <sa-button class="self-start" variant="outlined" size="small" [label]="skeletonLoading() ? 'Mostrar los datos' : 'Volver a cargar'" (onClick)="skeletonLoading.set(!skeletonLoading())" />
                                  </div>
                                }
                                @case ('lines') {
                                  <p class="text-caption-1-regular" [saSkeletonRegion]="true"><span class="block" data-sk-dynamic data-sk-lines>Hola, ¿tienen envío a domicilio? Es para la lámpara de escritorio, y me gustaría recibirla esta semana.</span></p>
                                }
                                @case ('box') {
                                  <div [saSkeletonRegion]="true"><span class="block h-20 w-32 rounded-xl" data-sk-dynamic data-sk-box></span></div>
                                }
                                @case ('round') {
                                  <div [saSkeletonRegion]="true"><span class="block size-14" data-sk-dynamic data-sk-round></span></div>
                                }
                                @case ('pill') {
                                  <div class="text-caption-2-semibold" [saSkeletonRegion]="true"><span class="inline-block px-3 py-1" data-sk-dynamic data-sk-box="pill">Por revisar</span></div>
                                }
                                @case ('rows') {
                                  <ul class="flex flex-col" [saSkeletonRegion]="true">
                                    @for (row of skeletonRows; track row.id) {
                                      <li class="flex items-center justify-between gap-4 border-b border-(--app-border-color) py-2.5 text-caption-1-regular last:border-b-0" data-sk-row>
                                        <strong class="text-caption-1-bold" data-sk-dynamic>{{ row.name }}</strong>
                                        <span data-sk-dynamic>{{ row.email }}</span>
                                      </li>
                                    }
                                  </ul>
                                }
                                @default {
                                  <p class="text-caption-1-regular" [saSkeletonRegion]="true"><span data-sk-dynamic>ana.lopez@ejemplo.com</span></p>
                                }
                              }
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(conversation-card,skeleton-region) -->
                            @case ('conversation-card') {
                              <!-- La fila que carga es un esqueleto dentro de la región que la envuelve. -->
                              <div [saSkeletonRegion]="item.inputs['loading'] === true">
                                <ng-container *ngComponentOutlet="outlets[entry.id]; inputs: item.inputs" />
                              </div>
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(checkbox) -->
                            @case ('checkbox') {
                              <sa-checkbox [formControl]="checkboxes[item.id]" [ariaLabel]="$any(item.inputs['ariaLabel'])" [indeterminate]="item.inputs['indeterminate'] === true" />
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(tooltip) -->
                            @case ('tooltip') {
                              @if (item.text) {
                                <sa-button variant="outlined"><span saTooltip="Texto de ayuda" [tooltipPosition]="$any(item.inputs['tooltipPosition'])">{{ item.text }}</span></sa-button>
                              } @else {
                                <sa-button [label]="$any(item.inputs['label'])" variant="outlined" saTooltip="Texto de ayuda" [tooltipPosition]="$any(item.inputs['tooltipPosition'])" [showDelay]="$any(item.inputs['showDelay'] ?? 0)" />
                              }
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(select) -->
                            @case ('select') {
                              @if (readonlySelects[item.id]; as control) {
                                <sa-select [formControl]="control" [label]="$any(item.inputs['label'])" [variant]="$any(item.inputs['variant'])" [options]="$any(item.inputs['options'])" optionLabel="label" optionValue="value" [readonlyInput]="true" />
                              } @else {
                                <ng-container *ngComponentOutlet="outlets[entry.id]; inputs: item.inputs" />
                              }
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(tabs) -->
                            @case ('tabs') {
                              <sa-tabs [tabs]="tabsOf(item)" [active]="activeOf(item)" (activeChange)="setActive(item, $event)" [variant]="$any(item.inputs['variant'] ?? 'default')" [size]="$any(item.inputs['size'] ?? 'default')" ariaLabel="Pestañas de ejemplo" />
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(modal) -->
                            @case ('modal') {
                              <sa-button label="Abrir" variant="outlined" size="small" (onClick)="openOverlay(entry, item)" />
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(drawer) -->
                            @case ('drawer') {
                              <sa-button label="Abrir" variant="outlined" size="small" (onClick)="openOverlay(entry, item)" />
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(toast) -->
                            @case ('toast') {
                              <sa-button label="Mostrar" variant="outlined" size="small" (onClick)="showToast(item)" />
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(search) -->
                            @case ('search') {
                              <sa-search [control]="searchControlOf(item)" [mode]="$any(searchModeOf(item))" [placeholder]="$any(item.inputs['placeholder'] ?? 'Buscar...')" [source]="$any(item.inputs['source'] ?? null)" [resultsLabel]="$any(item.inputs['resultsLabel'] ?? 'Resultados de la búsqueda')" (collapsedSearchClick)="expandSearch(item)" (keydown.escape)="collapseSearch(item, true)" (focusout)="onSearchFocusOut(item, $event)" />
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(reorder-list) -->
                            @case ('reorder-list') {
                              <sa-reorder-list [items]="reorderItemsOf(item)" [itemTemplate]="reorderRow" [trackBy]="byText" [styleClass]="$any(item.inputs['styleClass'] ?? '')" [handle]="item.inputs['handle'] === true" (reordered)="setReorderItems(item, $event)" />
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(media-preview) -->
                            @case ('media-preview') {
                              <sa-button label="Abrir" variant="outlined" size="small" (onClick)="openMedia.set(item.id)" />
                              <sa-media-preview [visible]="openMedia() === item.id" (visibleChange)="$event || openMedia.set(null)" [kind]="$any(item.inputs['kind'])" [url]="$any(item.inputs['url'])" [fileName]="$any(item.inputs['fileName'] ?? null)" />
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(site-header) -->
                            @case ('site-header') {
                              <div class="sa-scroll-inset h-72 overflow-y-auto rounded-xl border border-(--app-border-color) bg-(--app-panel-bg)" tabindex="0" role="group" [attr.aria-label]="'Página de ejemplo, ' + item.label">
                                <sa-site-header [brand]="$any(item.inputs['brand'])" [links]="$any(item.inputs['links'])" [actions]="$any(item.inputs['actions'])" [mode]="$any(item.inputs['mode'] ?? 'pill')" [actionsInMenu]="item.inputs['actionsInMenu'] === true" [mobileMenuActionIds]="$any(item.inputs['mobileMenuActionIds'] ?? [])" [ariaLabel]="'Navegación de ejemplo, ' + item.label" (navigate)="$event.event.preventDefault()" />
                                <div class="flex flex-col gap-4 p-6">
                                  <p class="text-caption-1-regular text-(--app-text-subtle)">Baja dentro de este recuadro para ver cómo cambia el header.</p>
                                  @for (block of siteHeaderBlocks; track block) {
                                    <div class="h-32 shrink-0 rounded-xl bg-(--app-panel-muted-bg)"></div>
                                  }
                                </div>
                              </div>
                            }
                            <!-- uis:end -->
                            <!-- uis:begin(carousel) -->
                            @case ('carousel') {
                              @if (item.inputs['mode'] === 'card') {
                                <sa-carousel mode="card" [autoPlay]="false" class="[--carousel-card-height:14rem] [--carousel-card-width:12rem]">
                                  @for (card of carouselCards; track card) {
                                    <article saCarouselItem [attr.data-carousel-key]="card" class="flex flex-col justify-end rounded-xl border border-(--app-border-color) bg-(--app-panel-bg) p-4">
                                      <h3 data-carousel-title class="text-caption-1-bold text-(--app-text-color)">{{ card }}</h3>
                                    </article>
                                  }
                                </sa-carousel>
                              } @else {
                                <ng-container *ngComponentOutlet="outlets[entry.id]; inputs: item.inputs" />
                              }
                            }
                            <!-- uis:end -->
                            @default {
                              <ng-container *ngComponentOutlet="outlets[entry.id]; inputs: item.inputs; injector: defaultsInjectorOf(entry); content: contentOf(entry, item)" />
                            }
                          }
                        </div>
                        <button sa-button type="button" data-chip class="rounded-full border bg-(--app-control-surface-bg) px-2 py-0.5 text-caption-2-semibold transition-colors" [class]="isSelected(entry, item) ? 'border-(--app-badge-soft-text) text-(--app-badge-soft-text)' : 'border-(--app-border-color) text-(--app-text-subtle) hover:text-(--app-text-color)'" [attr.aria-pressed]="isSelected(entry, item)" (click)="choose(entry, item)">{{ item.label }}</button>
                      </figure>
                    }
                  </div>
                </section>
              }
            }

            @if (optionsShown(entry); as options) {
              @if (options.length > 0) {
                <div class="flex flex-wrap gap-5 border-t border-(--app-border-color) pt-3" role="group" aria-label="Opciones">
                  @for (option of options; track option.id) {
                    <label class="flex items-center gap-2 text-caption-2-regular text-(--app-text-color)">
                      <sa-toggle [checked]="isOptionOn(entry, option)" (changed)="setOption(entry, option, $event)" [ariaLabel]="option.label" />
                      {{ option.label }}
                    </label>
                  }
                </div>
              }
            }

            <!-- uis:begin(modal|drawer) -->
            @switch (entry.id) {
              <!-- uis:begin(modal) -->
              @case ('modal') {
                <sa-modal [visible]="modalOpen()" (visibleChange)="modalOpen.set($event)" title="Título" [flush]="modalInputs().flush ?? false" [titleIcon]="modalInputs().titleIcon ?? null" [titleDotColor]="modalInputs().titleDotColor ?? null" [width]="modalInputs().width ?? '34rem'" [variant]="modalInputs().variant ?? 'default'" [showFooter]="modalInputs().showFooter ?? false" [closable]="modalInputs().closable ?? true" [dismissableMask]="modalInputs().dismissableMask ?? true" [draggable]="modalInputs().draggable ?? true" [resizable]="modalInputs().resizable ?? true">
                  <div class="flex flex-col gap-2 p-5 text-caption-1-regular text-(--app-text-color)">
                    <p>El contenido del diálogo.</p>
                    @if (modalLong()) {
                      @for (line of longText; track $index) {
                        <p>{{ line }}</p>
                      }
                    }
                  </div>
                  @if (modalInputs().showFooter) {
                    <div modal-footer class="flex justify-end gap-2 p-3">
                      <sa-button label="Cancelar" variant="outlined" size="small" (onClick)="modalOpen.set(false)" />
                      <sa-button label="Guardar" size="small" (onClick)="modalOpen.set(false)" />
                    </div>
                  }
                </sa-modal>
              }
              <!-- uis:end -->
              <!-- uis:begin(drawer) -->
              @case ('drawer') {
                <sa-drawer [visible]="drawerOpen()" (visibleChange)="drawerOpen.set($event)" ariaLabel="Panel de ejemplo" [position]="drawerInputs().position ?? 'left'" [width]="drawerInputs().width ?? null" [closable]="drawerInputs().closable ?? true" [dismissible]="drawerInputs().dismissible ?? true" [closeOnEscape]="drawerInputs().closeOnEscape ?? true" [density]="drawerInputs().density ?? 'comfortable'" [flush]="drawerInputs().flush ?? false" [closeIcon]="drawerInputs().closeIcon ?? 'X'" [closeLabel]="drawerInputs().closeLabel ?? 'Cerrar'">
                  <h3 drawer-header class="text-body-2-bold text-(--app-text-color)">Título del panel</h3>
                  <div class="flex flex-col gap-2 p-5 text-caption-1-regular text-(--app-text-color)">
                    <p>El contenido del panel.</p>
                    @if (drawerLong()) {
                      @for (line of longText; track $index) {
                        <p>{{ line }}</p>
                      }
                    }
                  </div>
                  @if (drawerFooter()) {
                    <div drawer-footer class="flex items-center gap-2.5">
                      <sa-button label="Cancelar" variant="outlined" size="small" (onClick)="drawerOpen.set(false)" />
                      <sa-button label="Guardar" size="small" (onClick)="drawerOpen.set(false)" />
                    </div>
                  }
                </sa-drawer>
              }
              <!-- uis:end -->
            }
            <!-- uis:end -->
          </div>

          <div class="flex flex-col gap-2">
            <h5 class="text-caption-2-semibold text-(--app-text-subtle)">
              Código de <code class="text-(--app-text-color)">{{ selectedOf(entry).label }}</code>
            </h5>
            <pre class="overflow-x-auto rounded-lg bg-(--app-panel-muted-bg) p-3 text-caption-2-regular text-(--app-text-color)"><code data-selected-code>{{ codeOf(entry) }}</code></pre>
            <button sa-button type="button" data-all-code-toggle class="flex w-fit items-center gap-1.5 text-caption-2-semibold text-(--app-text-color)" [attr.aria-expanded]="isCodeOpen(entry.id)" (click)="toggleCode(entry.id)">
              <span aria-hidden="true" class="inline-block transition-transform duration-200" [class.rotate-90]="isCodeOpen(entry.id)">▸</span>
              Código de todas las variantes
            </button>
            <div class="sa-collapse-grid grid-cols-[minmax(0,1fr)]" data-all-code [class.is-collapsed]="!isCodeOpen(entry.id)" [attr.inert]="isCodeOpen(entry.id) ? null : ''">
              <div>
                <pre class="overflow-x-auto rounded-lg bg-(--app-panel-muted-bg) p-3 text-caption-2-regular text-(--app-text-color)"><code>{{ entry.code }}

{{ allCode[entry.id]() }}</code></pre>
              </div>
            </div>
          </div>
        </div>
      </div>
    </article>
  } @empty {
    <p class="text-caption-1-regular text-(--app-text-subtle)">Ningún componente coincide con la búsqueda.</p>
  }
</section>

<!-- uis:begin(reorder-list) -->
<ng-template #reorderRow let-item>
  <div class="flex items-center gap-2 rounded-lg border border-(--app-border-color) bg-(--app-panel-bg) px-3 py-2 text-caption-1-regular text-(--app-text-color)">{{ item }}</div>
</ng-template>
<!-- uis:end -->
