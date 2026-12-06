# Configuración del Punto de Acceso (TP-Link Archer AX12)

El punto de acceso actúa como **Authenticator (NAS)** en la arquitectura IEEE 802.1X, encapsulando las tramas EAPOL recibidas desde los clientes inalámbricos hacia el servidor FreeRADIUS mediante paquetes UDP RADIUS.

## Parámetros Aplicados en la Consola de Administración

- **Dirección IP de gestión del AP:** `192.168.0.1` (Máscara `255.255.255.0`)
- **Nombre de red (SSID):** `Grupo3` (Banda 2.4 GHz / 5 GHz)
- **Modo de seguridad inalámbrica:** `WPA2/WPA3-Enterprise` (802.1X)
- **Versión / Cifrado:** `WPA2-Enterprise` con cifrado `AES-CCMP`
- **IP del Servidor RADIUS:** `192.168.0.184` (Interfaz host/WSL2 con FreeRADIUS `v3.2.10`)
- **Puerto de Autenticación RADIUS:** `1812` (UDP)
- **Puerto de Accounting RADIUS:** `1813` (UDP)
- **Secreto Compartido (*RADIUS Password*):** Almacenado en consola del AP y sincronizado con `/etc/freeradius/3.0/clients.conf` (omitido en el repositorio por política de seguridad).
- **Protected Management Frames (PMF / 802.11w):** Habilitado en modo *Capable/Opcional* (el hardware doméstico Archer AX12 en modo Enterprise restringe PMF estricto 192-bit CNSA; esta limitación queda documentada en el Runbook).
