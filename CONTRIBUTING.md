# Contribuir

## Alcance

Este repositorio está deliberadamente limitado al HP OMEN Transcend 14 con
placa `8C58`. No agregues identificadores de otras placas sin documentación
técnica, revisión del controlador y pruebas físicas en ese hardware.

## Flujo recomendado

1. Crea una rama descriptiva desde `main`.
2. Haz el cambio mínimo necesario.
3. Ejecuta `make check`.
4. Si modificaste el empaquetado, ejecuta `make dist VERSION=1.2.0`.
5. Extrae el artefacto y ejecuta `./install.sh --check`.
6. Documenta las pruebas físicas realizadas.

No pruebes comandos WMI o registros EC no documentados en equipos de terceros.
No simules velocidades intermedias alternando rápidamente AUTO y MAX.

## Reportes

Incluye:

- modelo completo y valor de `/sys/devices/virtual/dmi/id/board_name`;
- distribución y versión del kernel;
- salida de `./verify.sh`;
- pasos para reproducir el problema;
- registros relevantes sin credenciales ni datos personales.
