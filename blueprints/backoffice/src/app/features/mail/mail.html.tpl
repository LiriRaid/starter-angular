<section class="mail-page flex min-w-0 flex-col gap-5">
  @if (error()) {
    <div class="access-message" role="alert">
      <span class="text-caption-1-regular">{{ error() }}</span>
      <sa-button size="xsmall" variant="outlined" label="Reintentar" (onClick)="load()" />
    </div>
  }

  <div class="mail" [class.mail--open]="selected()" [class.show-client]="showClient()">
    <aside class="mail-list" aria-label="Conversaciones">
      <header class="list-head">
        <div class="list-title">
          <h1>Buzón</h1>
          @if (inbox(); as current) {
            <span class="list-count text-caption-2-semibold">{{ current.total }}</span>
          }
          <button sa-button type="button" class="list-search-toggle" [class.is-active]="searching()" [attr.aria-expanded]="searching()" aria-label="Buscar correo" (click)="toggleSearch()" saTooltip="Buscar correo">
            <sa-icon name="Search" size="18" />
          </button>
        </div>
        <!-- Acordeón: el buscador ya está puesto y solo cambia su alto, como en Conversaciones. -->
        <div class="list-search" [class.is-collapsed]="!searching()" [class.is-animated]="searched()" [attr.inert]="searching() ? null : ''">
          <div>
            <div><sa-search [control]="search" placeholder="Buscar por nombre, correo o asunto" /></div>
          </div>
        </div>
      </header>
      <ul class="mail-rows">
        @if (inbox(); as current) {
          @for (item of current.items; track item.email) {
            <li>
              <sa-conversation-card
                channel="mail"
                [name]="item.name || item.email"
                [photo]="item.photo"
                [at]="item.at"
                [prefix]="item.direction === 'out' ? business.name : ''"
                [preview]="item.snippet"
                [meta]="item.subject || '(sin asunto)'"
                [status]="statusOf(isNoReply(item.email), item.direction === 'out')"
                [waiting]="item.direction === 'in' && !isNoReply(item.email)"
                [unread]="item.unread"
                [active]="selected() === item.email"
                (choose)="open(item.email)"
              />
            </li>
          } @empty {
            <li class="mail-empty text-caption-2-regular">
              <span class="mail-blank-icon" aria-hidden="true"><sa-icon [name]="search.value ? 'Search' : 'Inbox'" size="30" /></span>
              <p>{{ search.value ? 'Nada coincide con la búsqueda.' : 'Todavía no hay correos.' }}</p>
            </li>
          }
          @if (hasMore()) {
            <li class="flex justify-center p-3"><sa-button size="xsmall" variant="outlined" label="Ver más conversaciones" (onClick)="more()" /></li>
          }
        } @else if (!error()) {
          @if (knownEmpty()) {
            <li class="mail-empty text-caption-2-regular">
              <span class="mail-blank-icon" aria-hidden="true"><sa-icon name="Inbox" size="30" /></span>
              <p>Todavía no hay correos.</p>
            </li>
          } @else {
            <li role="status" aria-label="Cargando el buzón" [saSkeletonRegion]="true">
              @for (row of loadingRows(); track row.id) {
                <sa-conversation-card channel="mail" [name]="row.name" [at]="row.at" [prefix]="row.out ? business.name : ''" [preview]="row.snippet" [meta]="row.subject" [status]="statusOf(row.auto, row.out)" [waiting]="!row.out && !row.auto" [unread]="row.unread" [loading]="true" />
              }
            </li>
          }
        }
      </ul>
    </aside>

    <article class="mail-view" aria-label="Conversación">
      @if (!selected()) {
        <div class="mail-blank">
          <span class="mail-blank-icon" aria-hidden="true"><sa-icon name="Mail" size="30" /></span>
          <p class="text-body-2-bold text-(--app-text-color)">Elige una conversación</p>
          <p class="text-caption-1-regular text-(--app-text-muted)">Aquí se ve lo que te escribieron y lo que se envió.</p>
        </div>
      } @else {
        <!-- El nombre y la foto ya los dice la fila: se ven desde que se abre. -->
        <header class="mail-head">
          <sa-button class="mail-back" size="small" variant="text" icon="ArrowLeft" ariaLabel="Volver a la lista" saTooltip="Volver a la lista" tooltipPosition="bottom" (onClick)="close()" />
          @if (finding()) {
            <sa-thread-find [messages]="searchable()" [within]="messagesList()" (found)="showFound($event)" (closed)="stopFinding()" />
          } @else {
          <sa-avatar shape="rounded" [imageUrl]="photo()" [alt]="name()" [label]="face()" [size]="38" [background]="tint()" />
          <div class="flex min-w-0 flex-1 flex-col">
            <h2 class="truncate text-body-2-bold text-(--app-text-color)">{{ name() }}</h2>
            <span class="mail-channel text-caption-2-regular"><sa-icon name="Mail" size="12" />Correo • {{ selected() }}</span>
          </div>
          <sa-popover class="thread-menu" position="bottom" [actions]="true" [items]="menu()" triggerIcon="Ellipsis" triggerIconSize="18" triggerSize="small" triggerVariant="text" triggerAriaLabel="Más opciones" triggerTooltip="Más opciones" optionVariant="text" (actionSelected)="menuAction($event)" />
          }
          <div class="mail-orders">
            @for (order of thread()?.orders; track order.id) {
              <a class="mail-order text-caption-3-semibold" routerLink="/orders" [queryParams]="{ status: order.status, order: order.id }">
                <sa-icon name="Receipt" size="13" />Pedido #{{ order.number }} · {{ statusNames[order.status] }}
              </a>
            }
            @if (!thread() && !problem()) {
              @for (row of pendingOrders(); track row) {
                <span class="mail-order text-caption-3-semibold" [saSkeletonRegion]="true" aria-hidden="true"><span data-sk-dynamic data-sk-box="pill"><sa-icon name="Receipt" size="13" />Pedido #0000 · Por revisar</span></span>
              }
            }
          </div>
        </header>

        <ol class="mail-messages" #messages>
          @if (thread()) {
            @for (entry of dated(); track entry.message.id) {
              @let message = entry.message;
              @if (entry.day) {
                <li class="mail-day"><span>{{ entry.day }}</span></li>
              }
              <li class="mail-row-message" [attr.data-message]="message.id" [class.is-found]="found() === message.id" [class.is-ours]="message.direction !== 'in'" [class.has-design]="message.direction !== 'note' && message.html">
                <!-- Ellos, su foto o sus iniciales; una nota, quien del equipo la escribió; los correos nuestros, las iniciales de la marca (o su foto). -->
                @if (message.direction === 'in') {
                  <sa-avatar shape="rounded" [size]="30" [imageUrl]="photo()" [alt]="name()" [label]="face()" [background]="tint()" />
                } @else if (message.direction === 'note' && message.author) {
                  <sa-avatar shape="rounded" [size]="30" [imageUrl]="message.authorPhoto ?? null" [alt]="message.author" [label]="initials(message.author)" [background]="color(message.author)" />
                } @else {
                  <sa-avatar class="brand-face" shape="rounded" [size]="30" [imageUrl]="business.photo || null" [alt]="business.name" [label]="businessInitials" [background]="color(business.name)" />
                }
                <div class="mail-message text-caption-1-regular" [class.mail-message--out]="message.direction === 'out'" [class.mail-message--note]="message.direction === 'note'">
                  <span class="mail-author text-caption-2-semibold">
                    @if (message.direction === 'note') {
                      <sa-icon name="FileText" size="12" />{{ noteAuthor(message.author) }}
                    } @else {
                      {{ message.direction === 'out' ? business.name : name() }}
                    }
                  </span>
                  @if (message.direction !== 'note') {
                    <p class="mail-subject">{{ message.subject || '(sin asunto)' }}</p>
                  }
                  @if (message.direction === 'out' && message.html) {
                    <__PREFIX__-mail-design [html]="message.html" [frame]="!message.automatic" (sized)="toEnd()" />
                  } @else if (message.direction === 'in' && message.html) {
                    <__PREFIX__-mail-design [html]="message.html" [external]="true" (sized)="finding() || toEnd()" />
                  } @else if (message.direction === 'note' && message.html) {
                    <div class="mail-rich" [innerHTML]="message.html"></div>
                  } @else {
                    <p class="mail-body">{{ message.body }}</p>
                  }
                  @for (file of message.files; track file.path) {
                    @if (file.type.startsWith('image/') && file.url) {
                      <button sa-button type="button" class="mail-file text-caption-2-regular" [attr.aria-label]="'Ver ' + file.name" (click)="viewing.set({ url: file.url, name: file.name })"><sa-icon name="Images" size="13" />{{ file.name }}</button>
                    } @else {
                      <a class="mail-file text-caption-2-regular" [href]="file.url" target="_blank" rel="noopener"><sa-icon name="Paperclip" size="13" />{{ file.name }}</a>
                    }
                  }
                  @if (message.direction === 'in' && !message.verified) {
                    <p class="mail-note mail-note--error text-caption-2-regular"><sa-icon name="ShieldCheck" size="13" />Remitente sin verificar: pudo escribirlo otra persona con su dirección.</p>
                  }
                  @if (message.attachments) {
                    <p class="mail-note text-caption-2-regular"><sa-icon name="Paperclip" size="13" />Traía {{ message.attachments }} {{ message.attachments === 1 ? 'adjunto' : 'adjuntos' }}. No se guardan: el comprobante se sube en «Mis pedidos».</p>
                  }
                  @if (state(message); as status) {
                    <p class="mail-note text-caption-2-regular" [class.mail-note--error]="message.failed">{{ status }}</p>
                  }
                  <time class="mail-time text-caption-2-regular" [attr.datetime]="message.at" [saTooltip]="full(message.at)" tooltipPosition="bottom">{{ ago(message.at) }}</time>
                </div>
              </li>
            }
          } @else if (!problem()) {
            <li class="mail-loading" role="status" aria-label="Abriendo la conversación" [saSkeletonRegion]="true">
              @for (item of shapes(); track item.id) {
                @if (item.day) {
                  <div class="mail-day"><span data-sk-dynamic data-sk-box="pill">{{ item.day }}</span></div>
                }
                <div class="mail-row-message" [class.is-ours]="item.from !== 'in'" [class.has-design]="item.kind === 'design'" data-sk-row>
                  <span class="block size-7.5 shrink-0 rounded-lg" data-sk-dynamic data-sk-box></span>
                  <div class="mail-message text-caption-1-regular">
                    <span class="mail-author text-caption-2-semibold" data-sk-dynamic>
                      @if (item.from === 'note') {
                        <sa-icon name="FileText" size="12" />
                      }
                      {{ item.author }}
                    </span>
                    @if (item.from !== 'note') {
                      <p class="mail-subject" data-sk-dynamic data-sk-lines>{{ item.subject }}</p>
                    }
                    @if (item.kind === 'design') {
                      <span class="mail-design-loading" data-sk-dynamic data-sk-box></span>
                    } @else {
                      <div [class.mail-rich]="item.from === 'note'">
                        @for (paragraph of item.paragraphs; track $index) {
                          @if (paragraph) {
                            <p class="mail-line" data-sk-dynamic data-sk-lines>{{ paragraph }}</p>
                          } @else {
                            <p class="mail-line">&nbsp;</p>
                          }
                        }
                      </div>
                    }
                    @for (file of item.attached; track file) {
                      <span class="mail-file text-caption-2-regular" data-sk-dynamic data-sk-box>adjunto.pdf</span>
                    }
                    @if (item.state) {
                      <p class="mail-note text-caption-2-regular"><span data-sk-dynamic>{{ item.state }}</span></p>
                    }
                    <span class="mail-time text-caption-2-regular" data-sk-dynamic>{{ ago(item.at) }}</span>
                  </div>
                </div>
              }
            </li>
          }
        </ol>

        @if (problem()) {
          <p class="px-4 text-caption-1-regular text-(--app-error-color)" role="alert">{{ problem() }}</p>
        }
        @if (canReply()) {
          <sa-composer mode="email" [noReply]="isNoReply(selected()!)" [to]="selected()!" [suggestedSubject]="subject()" [contactName]="name()" [busy]="sending()" (send)="send($event)" />
        }
      }
    </article>

    <aside class="mail-contact" aria-label="Datos del cliente">
      <div class="mail-contact-close">
        <sa-button variant="text" size="small" rounded="full" icon="ArrowLeft" ariaLabel="Volver al hilo" saTooltip="Volver al hilo" tooltipPosition="bottom" (onClick)="showClient.set(false)" />
      </div>
      @if (selected()) {
        <sa-contact-panel
          channel="mail"
          [name]="name()"
          [email]="selected()!"
          [photo]="photo()"
          [loading]="!thread()"
          [waiting]="waiting()"
          [since]="thread() ? since() : pendingSince()"
          [firstReply]="thread() ? firstReply() : pendingReply()"
          [answerable]="!isNoReply(selected()!)"
          [messages]="thread() ? count() : pendingCount()"
          [pendingOrders]="pendingOrders().length"
          [details]="thread()?.contact ?? null"
          [customerSince]="thread()?.contact?.since ?? null"
          [orders]="thread()?.orders ?? []"
        />
      } @else {
        <div class="mail-blank">
          <sa-icon name="IdCard" size="32" />
          <p class="text-caption-1-regular text-(--app-text-muted)">Sin conversación seleccionada.</p>
        </div>
      }
    </aside>
  </div>
</section>

<sa-media-preview [visible]="!!viewing()" (visibleChange)="$event || viewing.set(null)" kind="image" [url]="viewing()?.url ?? ''" [fileName]="viewing()?.name ?? null" />
