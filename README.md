# OMEN Cooling 8C58

Widget de Plasma 6 e instalador reproducible para controlar los perfiles
térmicos y **MAX Fan** en el HP OMEN Transcend 14 con placa base `8C58`.

> [!WARNING]
> Este proyecto reemplaza `hp-wmi` mediante DKMS y controla hardware desde un
> daemon con privilegios de root. Está probado exclusivamente en la placa
> `8C58` con CachyOS/Arch Linux. No lo instales en otros modelos.

## Funciones

- Perfiles reales del firmware: `cool`, `balanced` y `performance`.
- Activación y desactivación de MAX Fan.
- Lectura de RPM de los ventiladores CPU y GPU.
- Widget nativo para Plasma 6 con estados de carga y error.
- Instalador autocontenido para CachyOS/Arch.
- Política D-Bus restringida al usuario que realiza la instalación.
- Respaldo automático de archivos existentes antes de instalar.
- Verificador de placa, DKMS, perfiles, daemon, D-Bus y plasmoide.

## Qué controla realmente

Los perfiles Frío, Equilibrado y Rendimiento son políticas automáticas del
firmware. No representan porcentajes ni RPM fijas:

| Opción | Comportamiento |
| --- | --- |
| Frío | Prioriza una operación más fría y reduce la generación de calor. |
| Equilibrado | Usa la política normal del firmware. |
| Rendimiento | Habilita la política de alto rendimiento y la preferencia Turbo. |
| MAX | Fuerza ambos ventiladores al máximo mediante el control binario del firmware. |

La placa `8C58` no admite el modo manual continuo de RPM. El firmware rechaza
`pwm1_enable=1` con `EOPNOTSUPP`; por eso el proyecto no ofrece un slider de
porcentaje ficticio.

## Instalación

Descarga desde [Releases](../../releases/latest):

- `omen-cooling-8C58-installer-1.2.0.tar.zst`
- `omen-cooling-8C58-installer-1.2.0.tar.zst.sha256`

Verifica y extrae:

```bash
sha256sum -c omen-cooling-8C58-installer-1.2.0.tar.zst.sha256
tar --zstd -xf omen-cooling-8C58-installer-1.2.0.tar.zst
cd omen-cooling-8C58-installer
./install.sh --check
./install.sh
```

Reinicia el equipo y comprueba la instalación:

```bash
./verify.sh
```

Después abre **Añadir elementos gráficos** en Plasma, busca
**OMEN MAX Fan** y agrégalo al panel.

El instalador debe iniciarse como usuario normal. Solicitará privilegios
administrativos mediante `run0` o `sudo` solo para DKMS, el daemon y las
políticas del sistema.

## Desarrollo

```bash
make check
make dist VERSION=1.2.0
```

`make check` valida Bash, Python, JSON, XML, QML cuando las herramientas están
disponibles y busca secretos accidentales. `make dist` genera un instalador
autocontenido en `dist/`, junto con su suma SHA-256.

Consulta:

- [Arquitectura](docs/ARCHITECTURE.md)
- [Pruebas](docs/TESTING.md)
- [Cómo contribuir](CONTRIBUTING.md)
- [Avisos de terceros](THIRD_PARTY_NOTICES.md)

## Seguridad y recuperación

- D-Bus permite controlar el daemon únicamente al usuario que instaló el paquete.
- El instalador se niega a ejecutarse si la placa no es `8C58`.
- No descarga ni ejecuta scripts remotos.
- Las dependencias se obtienen exclusivamente con `pacman`.
- Los archivos anteriores se respaldan en
  `/var/backups/omen-cooling-installer/`.
- Si DKMS no compila, el proceso termina sin probar módulos alternativos.

## Créditos y licencia

El daemon se deriva de [OmenCtl](https://github.com/yunusemreyl/OmenCtl),
desarrollado por Yunus Emre YILMAZ y colaboradores. Los módulos conservan los
avisos y autores del kernel Linux y de OmenCtl.

El proyecto se distribuye bajo GPL-3.0-only. El código del plasmoide
mantiene su licencia MIT y los módulos conservan GPL-2.0-or-later. Consulta
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Este proyecto es independiente y no está afiliado, autorizado ni respaldado
por HP.
