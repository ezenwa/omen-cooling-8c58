# Soporte

## Antes de abrir un Issue

1. Confirma que la placa sea `8C58`:

   ```bash
   cat /sys/devices/virtual/dmi/id/board_name
   ```

2. Reinicia después de instalar DKMS.
3. Ejecuta `./verify.sh`.
4. Revisa los Issues existentes.

## Reportar un problema

Usa la plantilla de error en:

<https://github.com/ezenwa/omen-cooling-8c58/issues/new/choose>

Adjunta:

- modelo completo;
- distribución y kernel;
- salida de `verify.sh`;
- pasos para reproducir;
- registros relevantes sin datos personales.

El soporte se limita a la placa `8C58` y a la instalación documentada en
CachyOS/Arch Linux.
