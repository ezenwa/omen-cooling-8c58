# Changelog

Todos los cambios relevantes se documentarán en este archivo.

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
