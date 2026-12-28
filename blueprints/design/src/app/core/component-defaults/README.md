# core/component-defaults

El valor por defecto de cada componente `sa-`: lo que hace un componente cuando el código que lo usa no dice, para toda la
aplicación. Un botón `small` y `outlined` en todas partes, un input `in`, sin escribirlo en cada uno.

```
component-defaults/
  component-defaults.ts       el esquema, sanitizeComponentDefaults(), ComponentDefaultsService, SA_COMPONENT_DEFAULTS
  component-defaults.spec.ts
```

## Cómo lo lee un componente

Un valor explícito siempre gana; el valor por defecto solo rellena la entrada que quien lo usa dejó sin poner; y sin valor por defecto el componente
conserva el suyo, así que añadir esto no cambia nada hasta que se fija un valor.

```ts
readonly size = input<ButtonSize | undefined>(undefined);
private readonly defaults = injectComponentDefaults<{ size: ButtonSize }>('button');
readonly effectiveSize = computed(() => this.size() ?? this.defaults().size ?? 'medium');
```

`SA_COMPONENT_DEFAULTS` es una señal de los valores en vigor (`{ button: { size: 'small' } }`). Por defecto es la de
`ComponentDefaultsService`; un proyecto que dibuja sus componentes con valores fijos provee la suya.

## Qué puede ser un valor por defecto

`COMPONENT_DEFAULTS_SCHEMA` lista, para cada componente, las entradas que admiten un valor por defecto y los valores que puede tomar cada una.
`sanitizeComponentDefaults()` conserva solo eso, igual que las preferencias de diseño conservan solo los valores válidos: un componente, una
entrada o un valor que no está en la lista se descarta, y un documento viejo o editado nunca le da a un componente algo que
no entiende. Un componente entra en el esquema cuando lee su valor por defecto.

## Quién lo fija

`DesignPreferencesService` (`core/design-preferences`) guarda los valores en el documento de la plataforma, en
`preferences.componentDefaults`, y los pone aquí cada vez que cambian, así cada componente que los lee los sigue al
instante. La pestaña UI System muestra y cambia el valor por defecto de cada tarjeta.
