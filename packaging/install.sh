#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only

set -Eeuo pipefail

INSTALLER_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly INSTALLER_DIR
readonly PAYLOAD_DIR="${INSTALLER_DIR}/payload"
readonly DKMS_NAME="hp-rgb-lighting"
readonly DKMS_VERSION="1.2.3"
readonly PLASMOID_ID="com.ezenwa.omenmaxfan"
readonly SERVICE_NAME="com.yyl.hpmanager.service"
readonly EXPECTED_BOARD="8C58"

log() {
    printf '[OMEN] %s\n' "$*"
}

fail() {
    printf '[OMEN] ERROR: %s\n' "$*" >&2
    exit 1
}

verify_payload() {
    log "Verificando integridad del paquete…"
    (
        cd -- "${INSTALLER_DIR}"
        sha256sum --check --quiet SHA256SUMS
    ) || fail "El paquete está incompleto o alguno de sus archivos fue alterado."

    grep -Fq '"8C58"' \
        "${PAYLOAD_DIR}/dkms/${DKMS_NAME}-${DKMS_VERSION}/hp-wmi.c" \
        || fail "El controlador incluido no contiene soporte para la placa 8C58."

    if command -v python3 >/dev/null 2>&1; then
        python3 -c \
            'import pathlib; compile(pathlib.Path(__import__("sys").argv[1]).read_text(), __import__("sys").argv[1], "exec")' \
            "${PAYLOAD_DIR}/service/hp_manager_service.py"
        python3 -m json.tool "${PAYLOAD_DIR}/plasmoid/metadata.json" >/dev/null
    else
        log "Python se validará después de instalar las dependencias."
    fi
}

install_dependencies() {
    command -v pacman >/dev/null 2>&1 \
        || fail "Este instalador está preparado para CachyOS/Arch Linux (pacman)."

    local -a packages=(
        base-devel
        dkms
        python
        python-gobject
        python-pydbus
        qt6-tools
    )
    local module_dir
    local kernel_base
    local header_package

    for module_dir in /usr/lib/modules/*; do
        [[ -r "${module_dir}/pkgbase" ]] || continue
        kernel_base="$(<"${module_dir}/pkgbase")"
        [[ -n "${kernel_base}" ]] || continue
        header_package="${kernel_base}-headers"
        if pacman -Si "${header_package}" >/dev/null 2>&1; then
            packages+=("${header_package}")
        fi
    done

    log "Instalando dependencias y cabeceras necesarias…"
    pacman -S --needed "${packages[@]}"

    python3 -c \
        'import pathlib; compile(pathlib.Path(__import__("sys").argv[1]).read_text(), __import__("sys").argv[1], "exec")' \
        "${PAYLOAD_DIR}/service/hp_manager_service.py"
    python3 -m json.tool "${PAYLOAD_DIR}/plasmoid/metadata.json" >/dev/null
    python3 -c 'import gi, pydbus'
}

backup_existing_system() {
    local backup_root="$1"
    local target
    local -a targets=(
        "/usr/src/${DKMS_NAME}-${DKMS_VERSION}"
        "/usr/libexec/hp-manager/hp_manager_service.py"
        "/etc/systemd/system/${SERVICE_NAME}"
        "/etc/dbus-1/system.d/com.yyl.hpmanager.conf"
        "/usr/share/polkit-1/actions/com.yyl.hpmanager.policy"
        "/etc/hp-manager/state.json"
    )

    install -d -m 0700 -- "${backup_root}"

    for target in "${targets[@]}"; do
        [[ -e "${target}" ]] || continue
        cp -a --parents -- "${target}" "${backup_root}"
    done

    log "Respaldo previo guardado en ${backup_root}"
}

install_dkms() {
    local source_dir="${PAYLOAD_DIR}/dkms/${DKMS_NAME}-${DKMS_VERSION}"
    local target_dir="/usr/src/${DKMS_NAME}-${DKMS_VERSION}"

    [[ "${target_dir}" == "/usr/src/hp-rgb-lighting-1.2.3" ]] \
        || fail "Ruta DKMS inesperada; se canceló por seguridad."

    if dkms status -m "${DKMS_NAME}" -v "${DKMS_VERSION}" 2>/dev/null \
        | grep -q "${DKMS_NAME}/${DKMS_VERSION}"; then
        log "Retirando la compilación DKMS anterior…"
        dkms remove -m "${DKMS_NAME}" -v "${DKMS_VERSION}" --all
    fi

    rm -rf -- "${target_dir}"
    install -d -m 0755 -- "${target_dir}"
    install -m 0644 -- "${source_dir}/Makefile" "${target_dir}/Makefile"
    install -m 0644 -- "${source_dir}/dkms.conf" "${target_dir}/dkms.conf"
    install -m 0644 -- "${source_dir}/hp-rgb-lighting.c" "${target_dir}/hp-rgb-lighting.c"
    install -m 0644 -- "${source_dir}/hp-wmi.c" "${target_dir}/hp-wmi.c"

    log "Registrando y compilando hp-wmi mediante DKMS…"
    dkms add -m "${DKMS_NAME}" -v "${DKMS_VERSION}"
    dkms autoinstall -m "${DKMS_NAME}" -v "${DKMS_VERSION}"
    depmod -a

    dkms status -m "${DKMS_NAME}" -v "${DKMS_VERSION}" \
        | grep -q 'installed' \
        || fail "DKMS no reportó ningún kernel con el módulo instalado."
}

install_daemon() {
    local allowed_user="$1"
    local policy_temp

    getent passwd "${allowed_user}" >/dev/null \
        || fail "El usuario ${allowed_user} no existe."
    [[ "${allowed_user}" =~ ^[a-z_][a-z0-9_-]*\$?$ ]] \
        || fail "El nombre de usuario no se puede usar de forma segura en la política D-Bus."

    policy_temp="$(mktemp)"
    trap 'rm -f -- "${policy_temp:-}"' RETURN
    sed "s/@OMEN_ALLOWED_USER@/${allowed_user}/g" \
        "${PAYLOAD_DIR}/dbus/com.yyl.hpmanager.conf.in" >"${policy_temp}"

    systemctl stop "${SERVICE_NAME}" 2>/dev/null || true

    install -D -m 0755 \
        "${PAYLOAD_DIR}/service/hp_manager_service.py" \
        "/usr/libexec/hp-manager/hp_manager_service.py"
    install -D -m 0644 \
        "${PAYLOAD_DIR}/systemd/${SERVICE_NAME}" \
        "/etc/systemd/system/${SERVICE_NAME}"
    install -D -m 0644 \
        "${policy_temp}" \
        "/etc/dbus-1/system.d/com.yyl.hpmanager.conf"
    install -D -m 0644 \
        "${PAYLOAD_DIR}/polkit/com.yyl.hpmanager.policy" \
        "/usr/share/polkit-1/actions/com.yyl.hpmanager.policy"
    install -d -m 0755 /etc/hp-manager

    systemctl daemon-reload
    if ! systemctl reload dbus.service 2>/dev/null; then
        busctl call \
            org.freedesktop.DBus \
            /org/freedesktop/DBus \
            org.freedesktop.DBus \
            ReloadConfig
    fi
    systemctl enable --now "${SERVICE_NAME}"
    systemctl is-active --quiet "${SERVICE_NAME}" \
        || fail "El daemon OMEN no inició correctamente."

    trap - RETURN
    rm -f -- "${policy_temp}"
}

install_system() {
    local allowed_user="${1:-}"
    local board_name
    local timestamp
    local backup_root

    [[ "${EUID}" -eq 0 ]] || fail "La fase del sistema requiere privilegios administrativos."
    [[ -n "${allowed_user}" ]] || fail "No se recibió el usuario autorizado para D-Bus."

    board_name="$(< /sys/devices/virtual/dmi/id/board_name)"
    [[ "${board_name}" == "${EXPECTED_BOARD}" ]] \
        || fail "Este paquete es exclusivo para la placa ${EXPECTED_BOARD}; se detectó ${board_name}."

    verify_payload
    install_dependencies

    timestamp="$(date +%Y%m%d-%H%M%S)"
    backup_root="/var/backups/omen-cooling-installer/${timestamp}"
    backup_existing_system "${backup_root}"

    install_dkms
    install_daemon "${allowed_user}"

    log "Fase del sistema completada."
}

install_plasmoid() {
    local target_dir="${HOME}/.local/share/plasma/plasmoids/${PLASMOID_ID}"
    local backup_dir="${HOME}/.local/share/omen-cooling-installer/backups"
    local timestamp

    if [[ -d "${target_dir}" ]]; then
        timestamp="$(date +%Y%m%d-%H%M%S)"
        install -d -m 0700 -- "${backup_dir}"
        cp -a -- "${target_dir}" "${backup_dir}/${PLASMOID_ID}-${timestamp}"
        log "Widget anterior respaldado en ${backup_dir}"
    fi

    install -d -m 0755 -- "${target_dir}/contents/ui"
    install -m 0644 \
        "${PAYLOAD_DIR}/plasmoid/metadata.json" \
        "${target_dir}/metadata.json"
    install -m 0644 \
        "${PAYLOAD_DIR}/plasmoid/contents/ui/main.qml" \
        "${target_dir}/contents/ui/main.qml"

    log "Widget instalado para ${USER}."
}

run_system_phase() {
    local current_user="$1"
    local installer_path="$2"

    if command -v run0 >/dev/null 2>&1; then
        run0 "${installer_path}" --system "${current_user}"
    elif command -v sudo >/dev/null 2>&1; then
        sudo "${installer_path}" --system "${current_user}"
    else
        fail "Se necesita run0 o sudo para instalar el daemon y DKMS."
    fi
}

main() {
    local current_user
    local installer_path

    if [[ "${1:-}" == "--system" ]]; then
        install_system "${2:-}"
        return
    fi

    if [[ "${1:-}" == "--check" ]]; then
        verify_payload
        [[ "$(cat /sys/devices/virtual/dmi/id/board_name)" == "${EXPECTED_BOARD}" ]] \
            || fail "Este equipo no usa la placa ${EXPECTED_BOARD}."
        log "El paquete, los scripts y la placa son compatibles."
        return
    fi

    [[ "${EUID}" -ne 0 ]] \
        || fail "Ejecuta ./install.sh como usuario normal; el script solicitará permisos cuando sean necesarios."

    current_user="$(id -un)"
    installer_path="$(readlink -f -- "${BASH_SOURCE[0]}")"

    verify_payload
    run_system_phase "${current_user}" "${installer_path}"
    install_plasmoid

    log "Instalación terminada correctamente."
    log "Reinicia el equipo y después ejecuta: ${INSTALLER_DIR}/verify.sh"
    log "Tras reiniciar, añade \"OMEN MAX Fan\" al panel desde los widgets de Plasma."
}

main "$@"
