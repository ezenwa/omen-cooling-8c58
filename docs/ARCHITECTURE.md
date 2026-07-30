# Arquitectura

```mermaid
flowchart LR
    W[Widget Plasma 6] -->|qdbus6| D[Daemon com.yyl.hpmanager]
    D --> P[platform_profile]
    D --> H[hwmon / hp-wmi]
    P --> E[Embedded Controller]
    H --> E
    E --> F1[Ventilador CPU]
    E --> F2[Ventilador GPU]
```

## Componentes

### Plasmoide

`src/plasmoid/` contiene la interfaz QML. Consulta el daemon cada cinco
segundos con el popup abierto y cada treinta segundos cuando está cerrado.
Las acciones se ejecutan únicamente al pulsar el botón de confirmación.

### Daemon

`src/service/hp_manager_service.py` se ejecuta como root mediante systemd.
Expone por D-Bus:

- `GetCoolingInfo()`
- `SetCoolingLevel("cool"|"balanced"|"performance"|"max")`

Los tres perfiles térmicos escriben en
`/sys/firmware/acpi/platform_profile` y conservan los ventiladores en modo
automático. MAX utiliza `pwm1_enable=0`.

### Controlador

El módulo DKMS sustituye `hp-wmi` para registrar `8C58` en la lista de placas
OMEN con perfiles térmicos. El firmware sigue siendo responsable de las
curvas dinámicas.

### Seguridad

El daemon necesita root para acceder al hardware. La política D-Bus generada
durante la instalación permite enviar órdenes únicamente al usuario que
ejecutó el instalador, además de root.

## Limitación de RPM

En `8C58` existen `AUTO` y `MAX`, pero no objetivos manuales. El controlador
no publica `fan*_target` y rechaza `pwm1_enable=1`. El proyecto no intenta
forzar comandos WMI de otros modelos.
