<div class="chat" [style]="style()">
  @if (open()) {
    <section class="chat-panel" [attr.aria-label]="'Chat: ' + heading()">
      <header class="chat-head">
        @if (logo()) {
          <img [src]="logo()" alt="" width="36" height="36" />
        }
        <div class="chat-head-text">
          <strong class="text-body-2-bold">{{ heading() }}</strong>
          @if (subheading()) {
            <span class="text-caption-1-regular">{{ subheading() }}</span>
          }
        </div>
        <sa-button class="chat-close" variant="text" size="small" rounded="full" icon="X" iconSize="18" ariaLabel="Cerrar el chat" saTooltip="Cerrar el chat" (onClick)="open.set(false)" />
      </header>

      @if (session() && !fresh()) {
        <ol class="chat-messages" #messages>
          @for (entry of dated(); track entry.message.id) {
            @let message = entry.message;
            @if (entry.day) {
              <li class="chat-day text-caption-2-semibold">{{ entry.day }}</li>
            }
            @if (message.from === 'event') {
              <li class="chat-event text-caption-1-regular">Conversación finalizada</li>
            } @else {
              <li class="chat-line" [class.is-mine]="message.from === 'visitor'" [attr.data-message]="message.id">
                @if (message.from === 'support') {
                  <span class="chat-author text-caption-2-regular">{{ heading() }}</span>
                }
                @if (message.replyTo; as quoted) {
                  <sa-button class="chat-quote" variant="text" styleClass="chat-quote-button" (onClick)="goTo(quoted.id)">
                    <strong class="text-caption-2-bold">{{ quoted.from === 'visitor' ? 'Tú' : heading() }}</strong>
                    <span class="text-caption-1-regular">{{ quoted.preview }}</span>
                  </sa-button>
                }
                @if (message.from === 'visitor') {
                  @if (message.body) {
                    <p>{{ message.body }}</p>
                  }
                } @else if (message.body) {
                  <div class="chat-rich" [innerHTML]="message.body"></div>
                }
                @for (file of message.files; track file.path) {
                  @if (file.type.startsWith('image/') && links()[file.path]) {
                    <a [href]="links()[file.path]" target="_blank" rel="noopener"><img class="chat-image" [src]="links()[file.path]" [alt]="file.name" /></a>
                  } @else {
                    <a class="chat-file text-caption-1-regular" [href]="links()[file.path]" target="_blank" rel="noopener"><sa-icon name="FileText" size="16" />{{ file.name }}</a>
                  }
                }
                <time class="text-caption-2-regular">{{ message.at | date: 'h:mm a' }}</time>
              </li>
            }
          } @empty {
            <li class="chat-muted text-caption-1-regular" role="status">Abriendo tu conversación…</li>
          }
        </ol>
      }

      <form class="chat-form" [class.is-fresh]="!session() || fresh()" novalidate (submit)="submit($event)">
        @if (!session() || fresh()) {
          <p class="chat-muted text-caption-1-regular">Escríbenos tu pregunta. La respuesta aparece aquí: vuelve a abrir el chat para verla.</p>
        }
        @if (!session()) {
          @if (customer(); as who) {
            @if (accountName()) {
              <p class="chat-identity"><strong>{{ accountName() }}</strong><span class="text-caption-1-regular">{{ who.email }}</span></p>
            } @else {
              <p class="chat-identity"><span class="text-caption-1-regular">{{ who.email }}</span></p>
              <sa-input inputId="chat-name" label="Tu nombre" variant="on" autocomplete="name" [maxlength]="80" [value]="name()" (valueChange)="name.set($event)" />
            }
          } @else {
            <sa-input inputId="chat-name" label="Tu nombre" variant="on" autocomplete="name" [maxlength]="80" [value]="name()" (valueChange)="name.set($event)" />
            <sa-input inputId="chat-email" label="Tu correo" variant="on" type="email" autocomplete="email" [maxlength]="254" [value]="email()" (valueChange)="email.set($event)" />
          }
        }
        @if (!closed()) {
          <sa-textarea inputId="chat-message" placeholder="Escribe tu mensaje" [rows]="4" [maxlength]="2000" [value]="draft()" (valueChange)="draft.set($event)" (keydown.enter)="onEnter($event)" />
          @for (file of files(); track file) {
            <p class="chat-pending text-caption-1-regular">
              <sa-icon name="Paperclip" size="14" /><span>{{ file.name }}</span>
              <sa-button variant="text" size="small" rounded="full" icon="X" iconSize="14" [ariaLabel]="'Quitar ' + file.name" saTooltip="Quitar" (onClick)="removeFile(file)" />
            </p>
          }
        }
        @if (error()) {
          <p class="chat-error text-caption-1-semibold" role="alert">{{ error() }}</p>
        }
        <div class="chat-actions">
          @if (session() && !closed()) {
            <!-- Solo el icono, junto a Enviar: adentro, foto o PDF. -->
            <input #picker type="file" hidden multiple [accept]="accept()" (change)="attach(picker)" />
            <sa-popover class="chat-attach" position="top" [actions]="true" [items]="attachItems" triggerIcon="Paperclip" triggerIconSize="18" triggerSize="medium" triggerVariant="text" triggerStyleClass="chat-attach-trigger" triggerAriaLabel="Adjuntar archivos" triggerTooltip="Adjuntar archivos" optionVariant="text" (actionSelected)="chooseAttach($event, picker)" />
          }
          <sa-button class="chat-send" type="submit" [label]="closed() ? 'Nuevo chat' : session() ? 'Enviar' : 'Empezar chat'" [icon]="closed() ? 'MessageCircle' : 'ComposerSend'" styleClass="store-button w-full" [loading]="busy()" />
        </div>
      </form>
    </section>
    <span class="chat-pointer" aria-hidden="true"></span>
  }
  <sa-button class="chat-toggle" rounded="full" size="large" styleClass="chat-fab" iconSize="24" [icon]="open() ? 'X' : 'MessageCircle'" [ariaLabel]="open() ? 'Ocultar el chat' : 'Abrir el chat'" [ariaExpanded]="open()" [saTooltip]="open() ? 'Ocultar el chat' : 'Chatea con nosotros'" (onClick)="toggle()" />
</div>
