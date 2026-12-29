<section class="conversations" [class.has-open]="!!selected()" [class.show-client]="showClient()" aria-label="Conversaciones">
  <aside class="conversation-list">
    <header class="list-head">
      <div class="list-title">
        <h1>Conversaciones</h1>
        <span class="list-count text-caption-2-semibold">{{ total() }}</span>
        <button sa-button type="button" class="list-search-toggle" [class.is-active]="searching()" [attr.aria-expanded]="searching()" aria-label="Buscar conversación" (click)="toggleSearch()" saTooltip="Buscar conversación">
          <sa-icon name="Search" size="18" />
        </button>
      </div>
      <!-- Acordeón: el buscador ya está puesto y solo cambia su alto; montarlo al abrir daba un salto. -->
      <div class="list-search" [class.is-collapsed]="!searching()" [class.is-animated]="searched()" [attr.inert]="searching() ? null : ''">
        <div>
          <div><sa-search [control]="search" placeholder="Buscar por nombre o correo" /></div>
        </div>
      </div>
      <div class="list-filters">
        <div class="list-channels" role="group" aria-label="Canal">
          <button sa-button type="button" class="channel channel--all text-caption-2-bold" [class.is-active]="filter() === 'all'" [attr.aria-pressed]="filter() === 'all'" (click)="filter.set('all')">Todos</button>
          @for (channel of channels; track channel.id) {
            <button sa-button type="button" class="channel text-caption-2-bold" [class.is-active]="filter() === channel.id" [attr.aria-pressed]="filter() === channel.id" [attr.aria-label]="channel.label" [title]="channel.label" (click)="filter.set(channel.id)" [saTooltip]="channel.label">
              <sa-icon [name]="channel.icon" size="15" />
            </button>
          }
        </div>
        <sa-popover position="bottom" triggerIcon="SlidersHorizontal" triggerIconSize="14" triggerSize="small" triggerAriaLabel="Filtros" triggerTooltip="Filtros" [triggerStyleClass]="status() === 'all' ? '' : 'list-filtered'">
          <div class="list-statuses" role="group" aria-label="Estado">
            <p>Estado</p>
            @for (option of statuses; track option.id) {
              <button sa-button type="button" [class.is-active]="status() === option.id" [attr.aria-pressed]="status() === option.id" (click)="chooseStatus(option.id)">{{ option.label }}</button>
            }
          </div>
        </sa-popover>
      </div>
    </header>

    <ul class="conversation-rows">
      @if (listError()) {
        <li class="list-empty text-caption-1-regular" role="alert">
          <sa-icon name="MessagesSquare" size="32" />
          <span>{{ listError() }}</span>
        </li>
      } @else if (!loading()) {
        @for (item of list(); track item.id) {
          <li>
            <sa-conversation-card
              [name]="item.name"
              [photo]="item.photo"
              [tone]="item.status"
              [at]="item.lastAt"
              [prefix]="item.from === 'support' ? 'Soporte' : ''"
              [preview]="item.preview"
              [meta]="channelCode"
              [status]="statusLabels[item.status]"
              [attr.data-status]="item.status"
              [unread]="item.unread"
              [active]="selected() === item.id"
              (choose)="open(item.id)"
            />
          </li>
        } @empty {
          <li class="list-empty text-caption-1-regular">
            <sa-icon name="MessagesSquare" size="32" />
            <span>{{ search.value || status() !== 'all' ? 'Ninguna conversación coincide con los filtros.' : 'Todavía no hay conversaciones.' }}</span>
          </li>
        }
      } @else if (knownEmpty()) {
        <li class="list-empty text-caption-1-regular">
          <sa-icon name="MessagesSquare" size="32" />
          <span>Todavía no hay conversaciones.</span>
        </li>
      } @else {
        <li role="status" aria-label="Cargando las conversaciones" [saSkeletonRegion]="true">
          @for (row of loadingRows(); track row.id) {
            <sa-conversation-card [name]="row.name" [tone]="row.status" [at]="row.at" [prefix]="row.support ? 'Soporte' : ''" [preview]="row.preview" [meta]="channelCode" [status]="statusLabels[row.status]" [unread]="row.unread" [loading]="true" />
          }
        </li>
      }
    </ul>
  </aside>

  <article class="thread" aria-label="Conversación">
    @if (selected()) {
      <header class="thread-head">
        <sa-button class="conversation-back" size="small" variant="text" icon="ArrowLeft" ariaLabel="Volver a la lista" saTooltip="Volver a la lista" tooltipPosition="bottom" (onClick)="close()" />
        @if (current(); as shown) {
          @if (finding()) {
            <sa-thread-find [messages]="searchable()" [within]="messagesList()" (found)="showFound($event)" (closed)="stopFinding()" />
          } @else {
          <sa-avatar shape="rounded" [size]="38" [imageUrl]="shown.photo" [alt]="shown.name" [label]="initials(shown.name)" [background]="color(shown.name)" />
          <div class="flex min-w-0 flex-1 flex-col">
            <h2>{{ shown.name }}</h2>
            <span class="thread-channel text-caption-2-regular"><sa-icon name="MessagesSquare" size="12" />Chat web • {{ channelCode }}</span>
          </div>
          @if (canReply()) {
            <sa-select class="thread-status" inputId="chat-status" [options]="statusOptions" optionLabel="label" optionValue="value" optionIcon="icon" optionColor="color" [searchable]="false" [showErrorMessage]="false" [interactionDisabled]="busy()" [hideOptionLabel]="phone()" #picker [ngModel]="shown.status" (valueChange)="changeStatus($event, picker)" />
          }
          }
        } @else if (!error()) {
          <!-- Hasta que llega todo el hilo, su forma. -->
          <div class="thread-head-loading" [saSkeletonRegion]="true" data-sk-row>
            <span class="block size-9.5 shrink-0 rounded-lg" data-sk-dynamic data-sk-box></span>
            <div class="flex min-w-0 flex-col">
              <h2><span data-sk-dynamic>{{ nameFiller() }}</span></h2>
              <span class="thread-channel text-caption-2-regular"><sa-icon name="MessagesSquare" size="12" />Chat web • {{ channelCode }}</span>
            </div>
            @if (canReply()) {
              <span class="thread-status thread-status--loading" data-sk-dynamic data-sk-box></span>
            }
          </div>
        }
        <!-- El menú no depende de lo que llega: está desde que se abre. -->
        @if (current() ? !finding() : !error()) {
          <sa-popover class="thread-menu" position="bottom" [actions]="true" [items]="menu()" triggerIcon="Ellipsis" triggerIconSize="18" triggerSize="small" triggerVariant="text" triggerAriaLabel="Más opciones" triggerTooltip="Más opciones" optionVariant="text" (actionSelected)="menuAction($event)" />
        }
      </header>

      <ol class="thread-messages" #messages>
        @if (current(); as data) {
          @for (entry of entries(); track entry.id) {
            @if (entry.kind !== 'message') {
              <li class="thread-divider" [class.thread-event]="entry.kind === 'event'" [class.thread-day]="entry.kind === 'day'"><span>{{ entry.text }}</span></li>
            } @else {
              <li class="bubble-row" [class.is-found]="found() === entry.message.id" [class.is-ours]="entry.message.from !== 'visitor'" [attr.data-message]="entry.message.id" (appSwipeReply)="reply(entry.message)">
                @if (entry.message.from === 'visitor') {
                  <sa-avatar shape="rounded" [size]="30" [imageUrl]="data.photo" [alt]="data.name" [label]="initials(data.name)" [background]="color(data.name)" />
                } @else if (entry.message.from === 'note' && entry.message.author) {
                  <sa-avatar shape="rounded" [size]="30" [imageUrl]="entry.message.authorPhoto ?? null" [alt]="entry.message.author" [label]="initials(entry.message.author)" [background]="color(entry.message.author)" />
                } @else {
                  <sa-avatar class="brand-face" shape="rounded" [size]="30" [imageUrl]="business.photo || null" [alt]="business.name" [label]="businessInitials" [background]="color(business.name)" />
                }
                <div class="bubble text-caption-1-regular" [class.is-note]="entry.message.from === 'note'">
                  <div class="bubble-head">
                    <span class="bubble-author text-caption-2-semibold">
                      @if (entry.message.from === 'note') {
                        <sa-icon name="FileText" size="12" />
                      }
                      {{ entry.message.from !== 'note' ? author(entry.message.from) : noteAuthor(entry.message.author) }}
                    </span>
                    @if (canReply()) {
                      <button sa-button type="button" class="bubble-reply" aria-label="Responder a este mensaje" saTooltip="Responder" (click)="reply(entry.message)">
                        <sa-icon name="CornerUpLeft" size="12" />
                      </button>
                    }
                  </div>
                  @if (entry.message.replyTo; as quoted) {
                    <button sa-button type="button" class="bubble-quote text-caption-2-regular" [attr.aria-label]="'Ir al mensaje citado de ' + author(quoted.from)" (click)="goTo(quoted.id)">
                      <strong>{{ author(quoted.from) }}</strong>
                      <span>{{ quoted.preview }}</span>
                    </button>
                  }
                  @if (entry.message.body) {
                    @if (entry.message.from === 'visitor') {
                      <p class="bubble-body">{{ entry.message.body }}</p>
                    } @else {
                      <div class="bubble-rich" [innerHTML]="entry.message.body"></div>
                    }
                  }
                  @for (file of entry.message.files; track file.path) {
                    @if (file.type.startsWith('image/') && links()[file.path]; as link) {
                      <button sa-button type="button" class="bubble-photo" [attr.aria-label]="'Ver ' + file.name" (click)="viewing.set({ url: link.url, name: file.name })" [saTooltip]="'Ver ' + file.name"><img class="bubble-image" [src]="link.url" [alt]="file.name" (load)="toEnd()" /></button>
                    } @else {
                      <a class="bubble-file text-caption-2-regular" [href]="links()[file.path]?.url" target="_blank" rel="noopener">
                        <sa-icon name="FileText" size="16" />
                        <span>{{ file.name }}</span>
                        <span>{{ size(file) }}</span>
                      </a>
                    }
                  }
                  <span class="bubble-time text-caption-2-regular">
                    <time [attr.datetime]="entry.message.at" [saTooltip]="full(entry.message.at)" tooltipPosition="bottom">{{ ago(entry.message.at) }}</time>
                    @if (entry.message.from === 'support') {
                      <span class="bubble-check" [class.is-read]="seen(entry.message)" [attr.aria-label]="seen(entry.message) ? 'Leído' : 'Enviado'" role="img"><sa-icon name="CheckCheck" size="14" /></span>
                    }
                  </span>
                </div>
              </li>
            }
          }
        } @else if (!error()) {
          <li class="thread-loading" role="status" aria-label="Cargando la conversación" [saSkeletonRegion]="true">
            @for (item of shapes(); track item.id) {
              @if (item.day) {
                <div class="thread-divider thread-day"><span data-sk-dynamic data-sk-box="pill">{{ item.day }}</span></div>
              }
              @if (item.kind === 'event') {
                <div class="thread-divider thread-event"><span data-sk-dynamic data-sk-box="pill">Conversación resuelta</span></div>
              } @else {
                <div class="bubble-row" [class.is-ours]="item.from !== 'visitor'" data-sk-row>
                  <span class="block size-7.5 shrink-0 rounded-lg" data-sk-dynamic data-sk-box></span>
                  <div class="bubble text-caption-1-regular">
                    <div class="bubble-head">
                      <span class="bubble-author text-caption-2-semibold" data-sk-dynamic>
                        @if (item.from === 'note') {
                          <sa-icon name="FileText" size="12" />
                        }
                        {{ item.author }}
                      </span>
                      @if (canReply()) {
                        <span class="bubble-reply" aria-hidden="true"></span>
                      }
                    </div>
                    @if (item.quote) {
                      <span class="bubble-quote text-caption-2-regular" data-sk-dynamic data-sk-box><strong>Nombre</strong><span>Mensaje citado</span></span>
                    }
                    @if (item.kind === 'image') {
                      <span class="bubble-image bubble-image--loading" data-sk-dynamic data-sk-box></span>
                    } @else if (item.kind === 'file') {
                      <span class="bubble-file text-caption-2-regular" data-sk-dynamic data-sk-box><sa-icon name="FileText" size="16" /><span>archivo.pdf</span></span>
                    }
                    @if (item.paragraphs.length) {
                      <div class="bubble-text">
                        @for (paragraph of item.paragraphs; track $index) {
                          @if (paragraph) {
                            <p class="bubble-line" data-sk-dynamic data-sk-lines>{{ paragraph }}</p>
                          } @else {
                            <p class="bubble-line">&nbsp;</p>
                          }
                        }
                      </div>
                    }
                    <span class="bubble-time text-caption-2-regular" data-sk-dynamic>
                      {{ ago(item.at) }}
                      @if (item.from === 'support') {
                        <sa-icon name="CheckCheck" size="14" />
                      }
                    </span>
                  </div>
                </div>
              }
            }
          </li>
        }
      </ol>

      @if (canReply()) {
        <sa-composer [busy]="busy()" [replyTo]="replying()" [contactName]="contact()?.name ?? ''" (send)="send($event)" (cancelReply)="replying.set(null)" />
      }
    } @else {
      <div class="thread-empty text-caption-1-regular">
        <sa-icon name="MessageCircle" size="32" />
        <span>Selecciona una conversación de la lista para ver los mensajes.</span>
      </div>
    }
    @if (error()) {
      <p class="thread-error text-caption-1-regular" role="alert">{{ error() }}</p>
    }
  </article>

  <aside class="client" aria-label="Datos del cliente">
    <div class="client-close">
      <sa-button variant="text" size="small" rounded="full" icon="ArrowLeft" ariaLabel="Volver al hilo" saTooltip="Volver al hilo" tooltipPosition="bottom" (onClick)="showClient.set(false)" />
    </div>
    @if (selected() && contact(); as person) {
      <sa-contact-panel
        [name]="person.name"
        [email]="person.email"
        [photo]="person.photo"
        [verified]="person.verified"
        [loading]="!current()"
        [waiting]="waiting()"
        [status]="current()?.status ?? 'open'"
        [code]="channelCode"
        [since]="current()?.createdAt ?? pendingSince()"
        [firstReply]="current() ? firstReply() : pendingReply()"
        [messages]="current()?.messages?.length ?? pendingCount()"
        [pendingOrders]="pendingOrders()"
        [details]="current()?.profile ?? null"
        [customerSince]="current()?.customerSince ?? null"
        [orders]="current()?.orders ?? []"
      />
    } @else {
      <div class="thread-empty text-caption-1-regular">
        <sa-icon name="IdCard" size="32" />
        <span>Sin conversación seleccionada.</span>
      </div>
    }
  </aside>
</section>

<sa-media-preview [visible]="!!viewing()" (visibleChange)="$event || viewing.set(null)" kind="image" [url]="viewing()?.url ?? ''" [fileName]="viewing()?.name ?? null" />
