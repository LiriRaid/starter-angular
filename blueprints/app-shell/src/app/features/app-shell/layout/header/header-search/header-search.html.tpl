<div class="header-search relative w-full max-w-md">
  <sa-search
    [control]="control"
    [source]="source"
    placeholder="Buscar en la aplicación"
    (resultSelect)="go($event)"
  />
</div>
