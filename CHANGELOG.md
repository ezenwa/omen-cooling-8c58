# Changelog

Todos los cambios relevantes se documentarán en este archivo.

## [1.3.0] - 2026-07-30

### Añadido

- Aplicación automática del perfil térmico al cambiar el selector con ratón,
  teclado o tecnologías de asistencia.
- Estado de carga mientras D-Bus procesa el cambio de perfil.
- Restauración visual del perfil activo si el firmware rechaza la operación.

### Cambiado

- Eliminación del botón de confirmación para cambiar el nivel de refrigeración.

### Corregido

- Generación reproducible del instalador con metadatos normalizados.

## [1.2.1] - 2026-07-29

### Corregido

- Compatibilidad completa con ShellCheck en GitHub Actions.
- Generación del manifiesto interno sin leer y escribir sobre la misma ruta.
- Validación reproducible del instalador en Ubuntu y CachyOS/Arch.

## [1.2.0] - 2026-07-29

### Añadido

- Widget de Plasma 6 para perfiles térmicos y MAX Fan.
- Compatibilidad con la placa HP `8C58` en el módulo DKMS.
- Métodos D-Bus `GetCoolingInfo` y `SetCoolingLevel`.
- Instalador autocontenido para CachyOS/Arch.
- Política D-Bus restringida al usuario instalador.
- Verificación posterior al reinicio y manifiestos SHA-256.
- Documentación de arquitectura, desarrollo, seguridad y pruebas.

### Verificado

- `cool`, `balanced` y `performance` aceptados por el firmware.
- Rendimiento cambia la preferencia energética del CPU a `performance`.
- MAX cambia `pwm1_enable` a `0` y acelera físicamente ambos ventiladores.
- Restauración correcta del modo automático.
