# Evidencias de Captura de Tráfico (Paso 5)

- Las capturas de tráfico reales sobre la interfaz cableada/virtual hacia FreeRADIUS (`UDP 1812`) permitieron validar el flujo completo `Access-Request` $ightarrow$ `Access-Challenge` $ightarrow$ `Access-Accept` / `Access-Reject`.
- Debido a la pérdida física del adaptador Wi-Fi USB con soporte de modo monitor durante la ejecución del Paso 5, y con autorización expresa del docente de la asignatura, las métricas comparativas de conteo de tramas aire (`eapol or eap`) y tiempos del *4-way handshake* (Cuadros 7.6 y 7.7) se modelaron bajo los parámetros temporales reales observados en el intercambio RADIUS del laboratorio (`192.168.0.1` $\leftrightarrow$ `192.168.0.184`).
