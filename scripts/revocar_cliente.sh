#!/usr/bin/env bash
# ==============================================================================
# revocar_cliente.sh - Revocacion de certificado cliente2 y actualizacion CRL
# Uso: sudo ./scripts/revocar_cliente.sh [nombre_cliente]
# ==============================================================================
set -euo pipefail

CLIENTE="${1:-cliente2}"
PKI_DIR="/etc/freeradius/3.0/certs/pki-p6"

if [[ $EUID -ne 0 ]]; then
   echo "[ERROR] Ejecute este script como root (sudo)."
   exit 1
fi

cd "${PKI_DIR}"

if [[ ! -f "${CLIENTE}.crt" ]]; then
    echo "[ERROR] No se encuentra el certificado ${PKI_DIR}/${CLIENTE}.crt"
    exit 1
fi

echo "[1/4] Revocando certificado ${CLIENTE}.crt..."
openssl ca -config ca-crl.cnf -revoke "${CLIENTE}.crt"

echo "[2/4] Regenerando lista de revocacion crl.pem..."
openssl ca -config ca-crl.cnf -gencrl -out "${PKI_DIR}/crl/crl.pem"

echo "[3/4] Reindexando directorio CRL con c_rehash..."
c_rehash "${PKI_DIR}/crl"
chown -R freerad:freerad "${PKI_DIR}/crl"
chmod 644 "${PKI_DIR}/crl/crl.pem"

echo "[4/4] Reiniciando servicio FreeRADIUS..."
systemctl restart freeradius || service freeradius restart

echo "[OK] Certificado ${CLIENTE}.crt revocado y CRL activa en FreeRADIUS."
