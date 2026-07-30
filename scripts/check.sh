#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only

set -Eeuo pipefail

PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly PROJECT_DIR

cd -- "${PROJECT_DIR}"

printf 'Validando Bash…\n'
bash -n packaging/install.sh packaging/verify.sh scripts/check.sh scripts/build-release.sh

if command -v shellcheck >/dev/null 2>&1; then
    shellcheck packaging/install.sh packaging/verify.sh scripts/check.sh scripts/build-release.sh
fi

printf 'Validando Python…\n'
python3 -c \
    'import pathlib; p=pathlib.Path("src/service/hp_manager_service.py"); compile(p.read_text(), str(p), "exec")'

printf 'Validando metadata de Plasma…\n'
python3 -m json.tool src/plasmoid/metadata.json >/dev/null

printf 'Validando soporte 8C58…\n'
grep -Fq '"8C58"' src/driver/hp-rgb-lighting-1.2.3/hp-wmi.c

if command -v xmllint >/dev/null 2>&1; then
    printf 'Validando XML…\n'
    xmllint --noout \
        packaging/dbus/com.yyl.hpmanager.conf.in \
        packaging/polkit/com.yyl.hpmanager.policy
fi

if command -v qmllint >/dev/null 2>&1; then
    printf 'Validando QML…\n'
    qmllint src/plasmoid/contents/ui/main.qml
fi

printf 'Buscando secretos accidentales…\n'
if grep -RInE \
    --exclude-dir=.git \
    --exclude-dir=dist \
    --exclude='*.md' \
    '(BEGIN (RSA|OPENSSH|EC) PRIVATE KEY|api[_-]?key[[:space:]]*=|password[[:space:]]*=|token[[:space:]]*=)' \
    .; then
    printf 'Se encontraron patrones que deben revisarse.\n' >&2
    exit 1
fi

printf 'Validación completada.\n'
