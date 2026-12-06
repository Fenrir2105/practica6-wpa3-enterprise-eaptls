#!/usr/bin/env bash
# ==============================================================================
# generar_pki.sh - Construccion de la PKI minima para EAP-TLS (Practica 6)
# Uso: sudo ./scripts/generar_pki.sh
# ==============================================================================
set -euo pipefail

PKI_DIR="/etc/freeradius/3.0/certs/pki-p6"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CNF_SRC="${SCRIPT_DIR}/../config/pki/ca-crl.cnf"

if [[ $EUID -ne 0 ]]; then
   echo "[ERROR] Ejecute este script como root (sudo)."
   exit 1
fi

echo "[1/6] Creando estructura de directorios en ${PKI_DIR}..."
mkdir -p "${PKI_DIR}"/{crl,newcerts}
touch "${PKI_DIR}/index.txt"
echo "1000" > "${PKI_DIR}/serial"
echo "1000" > "${PKI_DIR}/crlnumber"
cp "${CNF_SRC}" "${PKI_DIR}/ca-crl.cnf"
cd "${PKI_DIR}"

echo "[2/6] Generando CA Raiz (CA-Redes-Inalambricas, RSA 4096, 1825 dias)..."
openssl req -x509 -newkey rsa:4096 -days 1825 -nodes   -keyout ca.key -out ca.crt   -subj "/C=EC/O=UCuenca-Lab/CN=CA-Redes-Inalambricas"

echo "[3/6] Emitiendo certificado del servidor RADIUS (CN=radius.lab, SAN=DNS:radius.lab, 825 dias)..."
openssl req -newkey rsa:2048 -nodes -keyout radius.key -out radius.csr   -subj "/C=EC/O=UCuenca-Lab/CN=radius.lab"
openssl ca -batch -config ca-crl.cnf -extensions server_cert   -days 825 -notext -md sha256 -in radius.csr -out radius.crt

echo "[4/6] Emitiendo certificados de cliente (cliente1 y cliente2, EKU=clientAuth)..."
for CLIENTE in cliente1 cliente2; do
    openssl req -newkey rsa:2048 -nodes -keyout "${CLIENTE}.key" -out "${CLIENTE}.csr"       -subj "/C=EC/O=UCuenca-Lab/CN=${CLIENTE}"
    openssl ca -batch -config ca-crl.cnf -extensions usr_cert       -days 825 -notext -md sha256 -in "${CLIENTE}.csr" -out "${CLIENTE}.crt"

    # Exportar paquete PKCS#12 para instalacion en dispositivos cliente (Android/Windows/Linux)
    openssl pkcs12 -export -out "${CLIENTE}.p12"       -inkey "${CLIENTE}.key" -in "${CLIENTE}.crt" -certfile ca.crt       -passout pass:ucuenca2026
done

echo "[5/6] Generando CRL inicial..."
openssl ca -config ca-crl.cnf -gencrl -out "${PKI_DIR}/crl/crl.pem"
c_rehash "${PKI_DIR}/crl"

echo "[6/6] Ajustando permisos para el usuario freerad..."
chown -R freerad:freerad "${PKI_DIR}"
chmod 640 "${PKI_DIR}"/*.key "${PKI_DIR}"/*.p12
chmod 644 "${PKI_DIR}"/*.crt "${PKI_DIR}/crl/crl.pem"

echo "[OK] PKI generada exitosamente en ${PKI_DIR}."
