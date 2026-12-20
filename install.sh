#!/usr/bin/env bash
# Winzap FastDNS - Official Bootstrap Installer
set -euo pipefail

REPO_RAW="https://raw.githubusercontent.com/wilderr19/winfastdns/main"
BIN_PATH="/usr/local/bin/winzap-fastdns"

if [ "$(id -u)" -ne 0 ]; then
    echo "[✗] Ejecuta este instalador como root (sudo -i)."
    exit 1
fi

case "$(uname -m)" in
    x86_64|amd64)  ARCH="amd64" ;;
    aarch64|arm64) ARCH="arm64" ;;
    *)
        echo "[✗] Arquitectura no soportada: $(uname -m) (requiere amd64 o arm64)."
        exit 1
        ;;
esac

if ! command -v curl >/dev/null 2>&1; then
    if command -v apt-get >/dev/null 2>&1; then
        DEBIAN_FRONTEND=noninteractive apt-get update -qq 2>/dev/null || true
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl ca-certificates >/dev/null 2>&1
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y -q curl ca-certificates >/dev/null 2>&1
    elif command -v yum >/dev/null 2>&1; then
        yum install -y -q curl ca-certificates >/dev/null 2>&1
    fi
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

BIN_NAME="winzap-fastdns-linux-${ARCH}"
BUST="?t=$(date +%s)"
echo "[i] Descargando Winzap FastDNS (${ARCH})..."
curl -fsSL --retry 3 --max-time 60 "${REPO_RAW}/SHA256SUMS${BUST}" -o "${TMP_DIR}/SHA256SUMS"
curl -fsSL --retry 3 --max-time 60 "${REPO_RAW}/bin/${BIN_NAME}${BUST}" -o "${TMP_DIR}/${BIN_NAME}"

if command -v sha256sum >/dev/null 2>&1; then
    EXP="$(awk -v f="$BIN_NAME" '$2==f {print $1}' "${TMP_DIR}/SHA256SUMS" | tr 'A-F' 'a-f')"
    GOT="$(sha256sum "${TMP_DIR}/${BIN_NAME}" | awk '{print $1}' | tr 'A-F' 'a-f')"
    if [ -n "$EXP" ] && [ "$EXP" != "$GOT" ]; then
        echo "[✗] Error de integridad SHA-256."
        exit 1
    fi
fi

chmod 755 "${TMP_DIR}/${BIN_NAME}"
systemctl stop winzap-fastdns >/dev/null 2>&1 || true
mv -f "${TMP_DIR}/${BIN_NAME}" "$BIN_PATH"
chmod 755 "$BIN_PATH"

exec "$BIN_PATH" -role install "$@"
