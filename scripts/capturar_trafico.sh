#!/usr/bin/env bash
# ==============================================================================
# capturar_trafico.sh - Captura de paquetes RADIUS (UDP 1812/1813) o EAPOL
# Uso: sudo ./scripts/capturar_trafico.sh <interfaz> <salida.pcap> [modo: radius|eapol]
# ==============================================================================
set -euo pipefail

if [[ $# -lt 2 ]]; then
    echo "Uso: sudo $0 <interfaz> <archivo_salida.pcap> [radius|eapol]"
    echo "Ejemplo RADIUS: sudo $0 eth0 evidencias/capturas/radius_eaptls.pcap radius"
    echo "Ejemplo Wi-Fi : sudo $0 wlan0mon evidencias/capturas/aire_eapol.pcap eapol"
    exit 1
fi

IFACE="$1"
OUT_FILE="$2"
MODO="${3:-radius}"

mkdir -p "$(dirname "${OUT_FILE}")"

if [[ "${MODO}" == "radius" ]]; then
    echo "[INFO] Capturando trafico RADIUS (UDP 1812/1813) en ${IFACE} -> ${OUT_FILE}"
    tcpdump -i "${IFACE}" -nn -s 0 "udp port 1812 or udp port 1813" -w "${OUT_FILE}"
elif [[ "${MODO}" == "eapol" ]]; then
    echo "[INFO] Capturando tramas EAPOL/802.1X en ${IFACE} -> ${OUT_FILE}"
    tcpdump -i "${IFACE}" -nn -s 0 "ether proto 0x888e" -w "${OUT_FILE}"
else
    echo "[ERROR] Modo no reconocido: ${MODO}. Use 'radius' o 'eapol'."
    exit 1
fi
