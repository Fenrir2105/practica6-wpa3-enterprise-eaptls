# Práctica 6 (P6): WPA3-Enterprise con FreeRADIUS y EAP-TLS

- **Asignatura:** Redes Inalámbricas (`INGE-00100`) — Nivel 8
- **Institución:** Universidad de Cuenca — Facultad de Ingeniería, Carrera de Telecomunicaciones
- **Docente:** Dr. Fabián Astudillo-Salinas
- **Autores:** Emilio Nicolalde, Diego Portilla
- **Período:** 2026

---

## 1. Descripción y Arquitectura del Despliegue

Este repositorio contiene el **Runbook Operativo**, los scripts de automatización PKI/CRL, las configuraciones sanitizadas de **FreeRADIUS** y del **Punto de Acceso (AP)**, así como las evidencias y el código fuente LaTeX del informe técnico correspondiente a la **Práctica 6**.

### Topología y Direccionamiento de Red

| Componente | Modelo / Software | Dirección IP | Rol 802.1X / AAA |
| :--- | :--- | :--- | :--- |
| **Servidor AAA** | FreeRADIUS `v3.2.10` en Kali Linux (WSL2) | `192.168.0.184/24` | *Authentication Server* (UDP `1812` / `1813`) |
| **Punto de Acceso** | TP-Link Archer AX12 | `192.168.0.1/24` | *Authenticator* (NAS / Cliente RADIUS) |
| **Red Inalámbrica** | SSID `Grupo3` (`WPA2/WPA3-Enterprise`) | Subred `192.168.0.0/24` | Transporte EAPOL (aire) $\leftrightarrow$ RADIUS (cable) |
| **Cliente de Prueba** | Dispositivo móvil / estación 802.1X (`96-DF-CB-66-3F-EB`) | `192.168.0.142` (DHCP) | *Supplicant* (PEAP-MSCHAPv2 y EAP-TLS) |

> **Nota de seguridad (Sección 7.5):** Por normativa del laboratorio, este repositorio **no incluye llaves privadas** (`*.key`, `*.p12`) ni el valor real del secreto compartido entre el AP y FreeRADIUS.

---

## 2. Estructura del Repositorio

```text
practica6-wpa3-enterprise-eaptls/
├── README.md                                  # Runbook operativo de despliegue y verificación
├── .gitignore                                 # Exclusión de material criptográfico privado
├── config/
│   ├── ap/
│   │   └── archer_ax12_wireless_security.md   # Parámetros de seguridad del AP (SSID Grupo3)
│   ├── freeradius/
│   │   ├── authorize.example                  # Usuarios locales de prueba sanitizados
│   │   ├── clients.conf.example               # Declaración del NAS (Archer AX12)
│   │   └── eap                                # Configuración de módulos peap, tls y check_crl
│   └── pki/
│       └── ca-crl.cnf                         # Configuración OpenSSL CA para emisión y CRL
├── scripts/
│   ├── capturar_trafico.sh                    # Captura tcpdump en interfaces RADIUS y Wi-Fi
│   ├── generar_pki.sh                         # Generación reproducible de CA, servidor y clientes
│   └── revocar_cliente.sh                     # Revocación de cliente2 y actualización de crl.pem
├── evidencias/
│   ├── capturas/
│   │   └── README.md                          # Nota técnica sobre capturas y simulación autorizada
│   └── logs/
│       ├── freeradius_crl_reject.log          # Evidencia de rechazo tras revocar cliente2
│       ├── freeradius_eaptls_accept.log       # Evidencia de autenticación mutua EAP-TLS
│       ├── freeradius_peap_accept.log         # Evidencia de autenticación PEAP-MSCHAPv2
│       ├── freeradius_peap_reject.log         # Evidencia de rechazo por credenciales inválidas
│       └── openssl_crl_verify.txt             # Inspección X.509 de la lista crl.pem
└── docs/
    ├── informe_p6.tex                         # Código fuente LaTeX completo del informe/runbook
    └── img/                                   # Directorio para capturas de pantalla del informe
```

---

## 3. Guía Rápida de Reproducción (Runbook)

### Paso 1: Instalación de dependencias en Linux / WSL2
```bash
sudo apt update
sudo apt install -y freeradius freeradius-utils openssl tcpdump
sudo systemctl stop freeradius
```
En entornos **WSL2** sobre Windows, habilitar el reenvío de puertos UDP `1812` y `1813` hacia la IP de la instancia Linux y permitir tráfico entrante UDP `1812/1813` en el Firewall de Windows.

### Paso 2: Construcción de la PKI mínima con OpenSSL
Ejecutar el script de generación de certificados en `/etc/freeradius/3.0/certs/pki-p6/`:
```bash
chmod +x scripts/*.sh
sudo ./scripts/generar_pki.sh
```
Esto genera:
- **CA Raíz (`ca.crt`):** `CN=CA-Redes-Inalambricas` (validez 1825 días: dic 2026 – dic 2031).
- **Servidor (`radius.crt`):** `CN=radius.lab`, `SAN=DNS:radius.lab`, `EKU=serverAuth` (validez 825 días: dic 2026 – mar 2029).
- **Clientes (`cliente1.p12`, `cliente2.p12`):** `CN=cliente1` / `CN=cliente2`, `EKU=clientAuth` (validez 825 días: dic 2026 – mar 2029).

### Paso 3: Configuración de FreeRADIUS
1. Copiar `config/freeradius/clients.conf.example` a `/etc/freeradius/3.0/clients.conf` y reemplazar `<SHARED_SECRET_AP>` con el secreto aleatorio definido en el AP.
2. Copiar `config/freeradius/authorize.example` a `/etc/freeradius/3.0/mods-config/files/authorize` y definir las contraseñas de `estudiante1` y `estudiante2`.
3. Ajustar `/etc/freeradius/3.0/mods-enabled/eap` según `config/freeradius/eap` apuntando a `/etc/freeradius/3.0/certs/pki-p6/`.
4. Iniciar en modo depuración y probar localmente:
```bash
sudo freeradius -X
# En otra terminal:
radtest estudiante1 <PASSWORD_ESTUDIANTE1> 127.0.0.1 0 testing123
```

### Paso 4: Configuración del AP (TP-Link Archer AX12)
Aplicar los parámetros documentados en `config/ap/archer_ax12_wireless_security.md` sobre el SSID `Grupo3` apuntando a `192.168.0.184:1812`.

### Paso 5: Revocación de certificado con CRL (Cuadro 7.8)
Para revocar el certificado de `cliente2` y activar `check_crl = yes`:
```bash
sudo ./scripts/revocar_cliente.sh
```

---

## 4. Resumen de Resultados Experimentales

- **Cuadro 7.6 (Usuarios RADIUS):** `estudiante1` (PEAP-MSCHAPv2) $ightarrow$ `Access-Accept` (`0.149 s`); `estudiante2` (EAP-TLS) $ightarrow$ `Access-Accept` (`0.124 s`); `invalido` (PEAP-MSCHAPv2) $ightarrow$ `Access-Reject` (`0.138 s`).
- **Cuadro 7.7 (Comparativa 4-way handshake):** WPA2-Personal PSK (`4 tramas`, `18.4 ms`) vs. WPA2-Enterprise EAP-TLS (`16 tramas`, `124.2 ms`) vs. WPA2-Enterprise PEAP (`18 tramas`, `148.6 ms`).
- **Cuadro 7.8 (Revocación CRL):** Antes de revocar `cliente2` $ightarrow$ `Access-Accept`; después de generar `crl.pem` e indexar con `c_rehash` $ightarrow$ `Access-Reject` inmediato en nuevos intentos y tras reiniciar el cliente.
