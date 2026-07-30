#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only

set -Eeuo pipefail

PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly PROJECT_DIR
readonly VERSION="${1:-1.3.0}"
readonly DIST_DIR="${PROJECT_DIR}/dist"
readonly BUNDLE_NAME="omen-cooling-8C58-installer"
readonly BUNDLE_DIR="${DIST_DIR}/${BUNDLE_NAME}"
readonly ARCHIVE_NAME="${BUNDLE_NAME}-${VERSION}.tar.zst"
readonly CHECKSUM_TEMP="${DIST_DIR}/.SHA256SUMS.tmp"
readonly RELEASE_EPOCH="${SOURCE_DATE_EPOCH:-0}"

[[ "${VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?$ ]] || {
    printf 'Versión inválida: %s\n' "${VERSION}" >&2
    exit 1
}

[[ "${RELEASE_EPOCH}" =~ ^[0-9]+$ ]] || {
    printf 'SOURCE_DATE_EPOCH inválido: %s\n' "${RELEASE_EPOCH}" >&2
    exit 1
}

[[ "${DIST_DIR}" == "${PROJECT_DIR}/dist" ]] || {
    printf 'Ruta dist inesperada; se canceló por seguridad.\n' >&2
    exit 1
}

rm -rf -- "${DIST_DIR}"
install -d -m 0755 \
    "${BUNDLE_DIR}/payload/dkms/hp-rgb-lighting-1.2.3" \
    "${BUNDLE_DIR}/payload/service" \
    "${BUNDLE_DIR}/payload/systemd" \
    "${BUNDLE_DIR}/payload/plasmoid/contents/ui" \
    "${BUNDLE_DIR}/payload/polkit" \
    "${BUNDLE_DIR}/payload/dbus" \
    "${BUNDLE_DIR}/LICENSES"

install -m 0755 "${PROJECT_DIR}/packaging/install.sh" "${BUNDLE_DIR}/install.sh"
install -m 0755 "${PROJECT_DIR}/packaging/verify.sh" "${BUNDLE_DIR}/verify.sh"
install -m 0644 "${PROJECT_DIR}/packaging/INSTALLER_README.md" "${BUNDLE_DIR}/README.md"
install -m 0644 "${PROJECT_DIR}/LICENSE" "${BUNDLE_DIR}/LICENSE"
install -m 0644 \
    "${PROJECT_DIR}/LICENSES/MIT.txt" \
    "${BUNDLE_DIR}/LICENSES/MIT.txt"
install -m 0644 \
    "${PROJECT_DIR}/THIRD_PARTY_NOTICES.md" \
    "${BUNDLE_DIR}/THIRD_PARTY_NOTICES.md"

cp -a \
    "${PROJECT_DIR}/src/driver/hp-rgb-lighting-1.2.3/." \
    "${BUNDLE_DIR}/payload/dkms/hp-rgb-lighting-1.2.3/"
install -m 0755 \
    "${PROJECT_DIR}/src/service/hp_manager_service.py" \
    "${BUNDLE_DIR}/payload/service/hp_manager_service.py"
install -m 0644 \
    "${PROJECT_DIR}/packaging/systemd/com.yyl.hpmanager.service" \
    "${BUNDLE_DIR}/payload/systemd/com.yyl.hpmanager.service"
install -m 0644 \
    "${PROJECT_DIR}/src/plasmoid/metadata.json" \
    "${BUNDLE_DIR}/payload/plasmoid/metadata.json"
install -m 0644 \
    "${PROJECT_DIR}/src/plasmoid/contents/ui/main.qml" \
    "${BUNDLE_DIR}/payload/plasmoid/contents/ui/main.qml"
install -m 0644 \
    "${PROJECT_DIR}/packaging/polkit/com.yyl.hpmanager.policy" \
    "${BUNDLE_DIR}/payload/polkit/com.yyl.hpmanager.policy"
install -m 0644 \
    "${PROJECT_DIR}/packaging/dbus/com.yyl.hpmanager.conf.in" \
    "${BUNDLE_DIR}/payload/dbus/com.yyl.hpmanager.conf.in"

(
    cd -- "${BUNDLE_DIR}"
    find . -type f ! -name SHA256SUMS -print0 \
        | sort -z \
        | xargs -0 sha256sum
) >"${CHECKSUM_TEMP}"
mv -- "${CHECKSUM_TEMP}" "${BUNDLE_DIR}/SHA256SUMS"

(
    cd -- "${DIST_DIR}"
    tar \
        --sort=name \
        --mtime="@${RELEASE_EPOCH}" \
        --owner=0 \
        --group=0 \
        --numeric-owner \
        --format=gnu \
        --zstd \
        -cf "${ARCHIVE_NAME}" \
        "${BUNDLE_NAME}"
    sha256sum "${ARCHIVE_NAME}" >"${ARCHIVE_NAME}.sha256"
)

printf 'Artefactos creados:\n'
printf '  %s\n' "${DIST_DIR}/${ARCHIVE_NAME}"
printf '  %s\n' "${DIST_DIR}/${ARCHIVE_NAME}.sha256"
