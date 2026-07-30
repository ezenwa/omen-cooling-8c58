#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only

set -u

readonly EXPECTED_BOARD="8C58"
readonly SERVICE_NAME="com.yyl.hpmanager.service"
readonly PLASMOID_ID="com.ezenwa.omenmaxfan"

failures=0

pass() {
    printf '✓ %s\n' "$*"
}

fail() {
    printf '✗ %s\n' "$*" >&2
    failures=$((failures + 1))
}

board_name="$(< /sys/devices/virtual/dmi/id/board_name)"
if [[ "${board_name}" == "${EXPECTED_BOARD}" ]]; then
    pass "Placa ${EXPECTED_BOARD} detectada"
else
    fail "Placa inesperada: ${board_name}"
fi

if systemctl is-active --quiet "${SERVICE_NAME}"; then
    pass "Daemon OMEN activo"
else
    fail "Daemon OMEN inactivo"
fi

module_path="$(modinfo -n hp-wmi 2>/dev/null || true)"
if [[ "${module_path}" == *"/updates/dkms/"* ]]; then
    pass "hp-wmi instalado desde DKMS: ${module_path}"
else
    fail "hp-wmi no apunta a la versión DKMS: ${module_path:-no encontrado}"
fi

installed_srcversion="$(modinfo -F srcversion hp-wmi 2>/dev/null || true)"
loaded_srcversion="$(
    if [[ -r /sys/module/hp_wmi/srcversion ]]; then
        cat /sys/module/hp_wmi/srcversion
    fi
)"
if [[ -n "${installed_srcversion}" \
    && "${loaded_srcversion}" == "${installed_srcversion}" ]]; then
    pass "El kernel está usando la versión DKMS de hp-wmi"
else
    fail "El kernel todavía no usa el hp-wmi instalado; reinicia el equipo"
fi

profile_choices="$(
    if [[ -r /sys/firmware/acpi/platform_profile_choices ]]; then
        cat /sys/firmware/acpi/platform_profile_choices
    fi
)"
if [[ " ${profile_choices} " == *" cool "* \
    && " ${profile_choices} " == *" balanced "* \
    && " ${profile_choices} " == *" performance "* ]]; then
    pass "Perfiles térmicos disponibles: ${profile_choices}"
else
    fail "No están disponibles los tres perfiles térmicos: ${profile_choices:-ninguno}"
fi

cooling_info="$(
    timeout 5s qdbus6 --system \
        com.yyl.hpmanager \
        /com/yyl/hpmanager \
        com.yyl.hpmanager.GetCoolingInfo 2>/dev/null || true
)"
if [[ "${cooling_info}" == *'"available": true'* \
    && "${cooling_info}" == *'"profiles":'* ]]; then
    pass "D-Bus OMEN responde: ${cooling_info}"
else
    fail "D-Bus OMEN no devolvió un estado válido"
fi

plasmoid_path="${HOME}/.local/share/plasma/plasmoids/${PLASMOID_ID}"
if [[ -f "${plasmoid_path}/metadata.json" \
    && -f "${plasmoid_path}/contents/ui/main.qml" ]]; then
    pass "Widget de Plasma instalado"
else
    fail "Widget de Plasma incompleto"
fi

if (( failures > 0 )); then
    printf '\nVerificación terminada con %d problema(s).\n' "${failures}" >&2
    exit 1
fi

printf '\nTodo está instalado y funcionando correctamente.\n'
