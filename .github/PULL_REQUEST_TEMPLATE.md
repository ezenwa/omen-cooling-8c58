## Resumen

Describe el cambio y por qué es necesario.

## Alcance

- [ ] Mantiene compatibilidad exclusiva y comprobada con `8C58`.
- [ ] No introduce comandos WMI/EC no documentados.
- [ ] No cambia archivos no relacionados.

## Validación

- [ ] Ejecuté `make check`.
- [ ] Ejecuté `make dist VERSION=1.2.0` si modifiqué el empaquetado.
- [ ] Extraje el artefacto y ejecuté `./install.sh --check`.
- [ ] Documenté cualquier prueba física realizada.

## Riesgos y recuperación

Explica efectos sobre DKMS, daemon, D-Bus, firmware o hardware y cómo volver al
estado anterior.
