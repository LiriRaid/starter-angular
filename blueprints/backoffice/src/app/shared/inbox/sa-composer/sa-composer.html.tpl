<div class="composer" [class.composer--note]="kind() === 'note'">
  <!-- Pestañas, campos del correo y formato en un solo bloque. -->
  <div class="composer-top">
    <div class="composer-tabs" role="group" aria-label="Tipo de mensaje">
      <sa-button variant="text" size="small" rounded="full" icon="ComposerSend" iconSize="14" [disabled]="noReply()" [label]="mode() === 'email' ? 'Responder correo' : 'Responder'" [styleClass]="'composer-tab' + (kind() === 'support' ? ' is-active' : '')" [ariaPressed]="kind() === 'support'" (onClick)="chooseKind('support')" />
      <sa-button variant="text" size="small" rounded="full" icon="FileText" iconSize="14" label="Nota interna" [styleClass]="'composer-tab composer-tab--note' + (kind() === 'note' ? ' is-active' : '')" [ariaPressed]="kind() === 'note'" (onClick)="chooseKind('note')" />
    </div>

    @if (noReply()) {
      <p class="composer-blocked text-caption-2-regular" role="note">Correo automático: no admite respuesta. Puedes dejar una nota para tu equipo.</p>
    }

    @if (mode() === 'email' && kind() === 'support') {
      <div class="composer-email">
        <label class="composer-email-field">
          <span>Para</span>
          <!-- Solo de lectura: la respuesta sale siempre al correo de la conversación. -->
          <input type="email" [value]="to()" readonly aria-readonly="true" />
        </label>
        <label class="composer-email-field">
          <span>Asunto</span>
          <input type="text" maxlength="300" placeholder="Asunto del correo" [value]="subject()" (input)="subject.set($any($event.target).value)" />
        </label>
      </div>
    }

    <div class="composer-toolbar" role="toolbar" aria-label="Formato">
      @for (tool of tools; track tool.mark) {
        <sa-button variant="text" size="small" [icon]="tool.icon" iconSize="15" [styleClass]="'composer-tool' + (active()[tool.mark] ? ' is-active' : '')" [ariaLabel]="tool.label" [ariaPressed]="!!active()[tool.mark]" [saTooltip]="tool.label" tooltipPosition="bottom" [showDelay]="300" (onClick)="format(tool.mark)" />
        @if (tool.mark === 'italic') {
          <span class="composer-divider" aria-hidden="true"></span>
        }
      }
    </div>
  </div>

  @if (replyTo(); as quoted) {
    <div class="composer-quote" role="group" aria-label="Respondiendo a un mensaje">
      <span class="composer-quote-text text-caption-2-regular">
        <strong>Respondiendo a {{ quoted.author }}</strong>
        <span>{{ quoted.preview }}</span>
      </span>
      <sa-button variant="text" size="xsmall" rounded="full" icon="CloseCircle" ariaLabel="Cancelar respuesta" saTooltip="Cancelar respuesta" (onClick)="cancelReply.emit()" />
    </div>
  }

  @if (files().length) {
    <ul class="composer-files" aria-label="Adjuntos por enviar">
      @for (file of files(); track file) {
        <li class="composer-file text-caption-2-regular">
          <sa-icon [name]="file.type === 'application/pdf' ? 'FileText' : 'Images'" size="16" />
          <span class="composer-file-name">{{ file.name }}</span>
          <span class="composer-file-size">{{ size(file.size) }}</span>
          <sa-button variant="text" size="xsmall" rounded="full" icon="CloseCircle" iconSize="14" [ariaLabel]="'Quitar ' + file.name" saTooltip="Quitar" (onClick)="remove(file)" />
        </li>
      }
    </ul>
  }

  <div class="composer-editor" #editor></div>

  @if (problem()) {
    <p class="composer-problem text-caption-2-regular" role="alert">{{ problem() }}</p>
  }

  <!-- La lista de menciones se abre junto al cursor, sobre este punto invisible. -->
  <span #mentionAnchor class="composer-anchor" aria-hidden="true"></span>
  <sa-popover #mentionPopover position="top" triggerIcon="AtSign" triggerAriaLabel="Personas para mencionar" triggerStyleClass="composer-anchor-trigger">
    <div class="composer-people">
      <p>Mencionar — se le envía una notificación</p>
      <div role="listbox" aria-label="Personas del equipo para mencionar">
        @for (person of people(); track person.id; let index = $index) {
          <button sa-button type="button" role="option" class="composer-person text-caption-1-semibold" [class.is-active]="index === chosen()" [attr.aria-selected]="index === chosen()" (mousedown)="$event.preventDefault()" (click)="mention(person)">
            <sa-avatar [size]="30" mode="presence" [presenceStatus]="person.presence ?? 'invisible'" [imageUrl]="person.avatarUrl ?? null" [label]="initials(person.name)" [background]="color(person.name)" [alt]="person.name" />
            <span class="composer-person-text">
              <span>{{ person.name }}</span>
              <small>{{ person.role ? person.role + ' · ' : '' }}{{ presence[person.presence ?? 'invisible'] }}</small>
            </span>
          </button>
        } @empty {
          <p class="composer-people-empty">Nadie coincide con esa búsqueda</p>
        }
      </div>
    </div>
  </sa-popover>

  <div class="composer-foot">
    <div class="composer-actions">
      <sa-button variant="text" size="small" rounded="full" icon="WorkOrders" iconSize="16" label="Respuestas guardadas" styleClass="composer-footer-btn composer-collapsible" saTooltip="Respuestas guardadas" (onClick)="openReplies()" />

      @if (kind() === 'note') {
        <sa-button variant="outlined" severity="secondary" size="small" rounded="full" icon="AtSign" iconSize="16" label="Mencionar" styleClass="composer-mention-btn composer-collapsible" saTooltip="Mencionar" (mousedown)="$event.preventDefault()" (onClick)="startMention()" />
      }

      <sa-popover #emojiPopover position="top" triggerIcon="Emoji" triggerIconSize="18" triggerVariant="text" triggerSize="small" triggerAriaLabel="Insertar emoji" triggerTooltip="Insertar emoji">
        <div class="composer-emojis">
          @for (emoji of emojis; track emoji) {
            <button sa-button type="button" class="composer-emoji" [attr.aria-label]="emoji" (click)="addEmoji(emoji)">{{ emoji }}</button>
          }
        </div>
      </sa-popover>

      <input #picker type="file" hidden multiple [accept]="accept()" (change)="attach(picker)" />
      <sa-popover position="top" [actions]="true" [items]="attachItems" triggerIcon="Paperclip" triggerIconSize="18" triggerVariant="text" triggerSize="small" triggerAriaLabel="Adjuntar archivo" triggerTooltip="Adjuntar archivo" optionVariant="text" (actionSelected)="chooseAttach($event, picker)" />
    </div>

    <sa-button size="small" rounded="full" [icon]="kind() === 'note' ? 'FileText' : 'ComposerSend'" [label]="sendLabel()" [styleClass]="kind() === 'note' ? 'composer-save-note' : ''" [loading]="busy()" [disabled]="empty()" [saTooltip]="sendLabel() + ' (Ctrl+Enter)'" [showDelay]="300" (onClick)="submit()" />
  </div>
</div>

<sa-modal [(visible)]="linking" title="Agregar enlace" titleIcon="Link" width="26rem" [showFooter]="true">
  <div class="composer-form">
    <sa-input inputId="composer-link-text" label="Texto" variant="on" placeholder="Texto visible del enlace" [value]="linkText()" (valueChange)="linkText.set($event)" />
    <sa-input inputId="composer-link-url" label="Enlace" variant="on" placeholder="https://" [value]="linkUrl()" (valueChange)="linkUrl.set($event)" />
  </div>
  <div modal-footer class="composer-modal-actions">
    <sa-button type="button" variant="outlined" label="Cancelar" (onClick)="linking.set(false)" />
    <sa-button label="Guardar" icon="Check" [disabled]="!linkUrl().trim()" (onClick)="applyLink()" />
  </div>
</sa-modal>

<sa-modal [(visible)]="repliesOpen" [title]="editing() === 'new' ? 'Nueva respuesta guardada' : editing() ? 'Editar respuesta guardada' : 'Respuestas guardadas'" titleIcon="WorkOrders" width="30rem" [showFooter]="!!editing()">
  @if (!editing()) {
    <div class="composer-replies-bar">
      <sa-search class="composer-replies-search" [control]="replySearch" placeholder="Buscar respuestas…" />
      <sa-button size="small" rounded="full" icon="Add" iconSize="16" label="Nueva" (onClick)="editReply('new')" />
    </div>

    <ul class="composer-replies">
      @for (reply of found(); track reply.id) {
        <li class="composer-reply-row">
          <button sa-button type="button" class="composer-reply" (click)="useReply(reply)">
            <span class="composer-reply-title text-caption-1-semibold">{{ reply.title }}</span>
            <span class="composer-reply-body text-caption-2-regular">{{ preview(reply.body) }}</span>
          </button>
          <sa-button variant="text" size="small" icon="Edit" iconSize="14" [ariaLabel]="'Editar ' + reply.title" saTooltip="Editar" (onClick)="editReply(reply)" />
          <sa-button variant="text" size="small" severity="danger" icon="Trash2" iconSize="14" [ariaLabel]="'Borrar ' + reply.title" saTooltip="Borrar" (onClick)="forgetReply(reply)" />
        </li>
      } @empty {
        <li class="composer-replies-empty text-caption-2-regular">{{ replies() === null ? 'Cargando…' : 'Todavía no hay respuestas guardadas.' }}</li>
      }
    </ul>
    <p class="composer-replies-hint text-caption-2-regular"><code>{{ '{{cliente}}' }}</code> y <code>{{ '{{marca}}' }}</code> se completan al insertar.</p>
  } @else {
    <div class="composer-form">
      <sa-input inputId="composer-reply-title" label="Título" variant="on" [maxlength]="60" placeholder="Ej. Saludo inicial" [value]="draftTitle()" (valueChange)="draftTitle.set($event)" />
      <sa-textarea inputId="composer-reply-body" label="Mensaje" variant="on" [rows]="5" [maxlength]="2000" [value]="draftBody()" (valueChange)="draftBody.set($event)" />
      <p class="composer-replies-hint text-caption-2-regular">
        Insertar:
        <sa-button variant="outlined" size="xsmall" rounded="full" [label]="'{{cliente}}'" (onClick)="insertVariable('cliente')" />
        <sa-button variant="outlined" size="xsmall" rounded="full" [label]="'{{marca}}'" (onClick)="insertVariable('marca')" />
      </p>
    </div>
  }

  <div modal-footer class="composer-modal-actions">
    @if (editing()) {
      <sa-button type="button" variant="outlined" label="Cancelar" (onClick)="editing.set(null)" />
      <sa-button label="Guardar" icon="Check" [disabled]="!draftTitle().trim() || !draftBody().trim()" (onClick)="keepReply()" />
    }
  </div>
</sa-modal>
