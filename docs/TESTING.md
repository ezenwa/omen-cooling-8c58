# Pruebas

## Validación estática

Ejecuta:

```bash
make check
```

Comprueba:

- sintaxis Bash;
- sintaxis Python sin generar bytecode;
- `metadata.json`;
- presencia del identificador `8C58`;
- XML y QML cuando `xmllint`/`qmllint` están disponibles;
- patrones habituales de secretos.

## Artefacto

```bash
make dist VERSION=1.2.0
tmp_dir="$(mktemp -d)"
tar --zstd -xf dist/omen-cooling-8C58-installer-1.2.0.tar.zst -C "$tmp_dir"
"$tmp_dir/omen-cooling-8C58-installer/install.sh" --check
```

## Prueba física confirmada

Equipo:

- HP OMEN Transcend 14
- placa base `8C58`
- CachyOS
- kernel `7.1.5-1-cachyos`

Resultados:

| Nivel | Resultado |
| --- | --- |
| Frío | D-Bus `OK`; `platform_profile=cool`; ventiladores en AUTO |
| Equilibrado | D-Bus `OK`; `platform_profile=balanced`; ventiladores en AUTO |
| Rendimiento | D-Bus `OK`; `platform_profile=performance`; CPU EPP `performance` |
| MAX | D-Bus `OK`; `pwm1_enable=0`; ambos ventiladores aceleraron físicamente |

Tras la prueba se restauró el control automático. No se registraron errores
WMI, térmicos ni del daemon.
