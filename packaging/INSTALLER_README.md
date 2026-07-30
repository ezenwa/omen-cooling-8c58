# Instalador de OMEN Cooling para HP 8C58

Este paquete restaura la configuración funcional del HP OMEN Transcend 14
con placa `8C58` después de formatear CachyOS o Arch Linux.

Autor y mantenedor: [Joshua Ezenwa Carrasco](https://github.com/ezenwa).

Incluye:

- `hp-wmi` y `hp-rgb-lighting` 1.2.3 mediante DKMS;
- soporte de perfiles térmicos `cool`, `balanced` y `performance`;
- daemon `com.yyl.hpmanager` con control D-Bus;
- widget de Plasma `OMEN MAX Fan`;
- política D-Bus limitada al usuario que ejecuta la instalación;
- copias de seguridad antes de reemplazar instalaciones existentes.

## Requisitos

- HP OMEN con placa base `8C58`;
- CachyOS o Arch Linux;
- conexión a Internet para instalar dependencias con `pacman`;
- `run0` o `sudo`;
- Plasma 6 para utilizar el widget.

El instalador se negará a continuar si detecta otra placa.

## Instalación después de formatear

1. Extrae el paquete en una carpeta de tu usuario.
2. Abre una terminal dentro de `omen-cooling-8C58-installer`.
3. Ejecuta:

   ```bash
   chmod +x install.sh verify.sh
   ./install.sh --check
   ./install.sh
   ```

4. Revisa la lista de paquetes que muestre `pacman` y confirma.
5. Reinicia el equipo para cargar el `hp-wmi` nuevo.
6. Verifica:

   ```bash
   ./verify.sh
   ```

7. En Plasma, abre **Añadir elementos gráficos**, busca
   **OMEN MAX Fan** y colócalo en el panel.

No ejecutes `install.sh` directamente con `sudo`. Debe iniciarse como usuario
normal; el propio script solicitará permisos administrativos para la fase del
sistema.

## Copias de seguridad y recuperación

Si ya existen archivos de una instalación anterior, se guardan en:

```text
/var/backups/omen-cooling-installer/FECHA-HORA/
```

El widget anterior se respalda en:

```text
~/.local/share/omen-cooling-installer/backups/
```

Si DKMS no compila, el instalador termina con error y no intenta descargar ni
usar controladores alternativos. No descarga scripts remotos ni ejecuta código
desde Internet; únicamente `pacman` obtiene dependencias de los repositorios
configurados del sistema.

## Importante

Guarda el archivo comprimido fuera del disco que vayas a formatear: memoria
USB, disco externo o almacenamiento en la nube. Conservarlo únicamente en
`Documentos` no protege el instalador frente a un formateo.

## Origen

El daemon se basa en
[OmenCtl](https://github.com/yunusemreyl/OmenCtl).
El módulo `hp-wmi` se distribuye bajo GPL y contiene la adaptación comprobada
para la placa `8C58`.
