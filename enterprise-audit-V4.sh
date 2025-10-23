#!/bin/bash
# auditoria_jesus_v4.0.sh - Mega Auditoría de Red y Sistemas
# Realizado por Jesus Rodriguez - Ultra Edition 🚀

echo "==========================================="
echo " 🚀 Mega Auditoría de Red y Sistemas v4.0"
echo " 📋 Autor: Jesus Rodriguez"
echo "==========================================="

# 📋 Nombre automático: día y hora
AUDIT_NAME=$(date +%F_%H-%M)

# 📂 Guardar resultados en Documents/Auditorias
USER_HOME=$(eval echo ~$SUDO_USER)
RESULTS_DIR="$USER_HOME/Documents/Auditorias/AUDITORIA_$AUDIT_NAME"
mkdir -p "$RESULTS_DIR"
echo "[+] Los resultados se guardarán en: $RESULTS_DIR"

# 🖥️ Detección automática o manual del rango de red
read -p "¿Usar detección automática de red? [S/n]: " AUTO_DETECT
if [[ "$AUTO_DETECT" =~ ^[Nn]$ ]]; then
    read -p "🔹 Introduce el rango de red o IP objetivo (ej: 192.168.1.0/24 o 10.0.0.5): " NET_RANGE
    echo "[+] Rango de red manual establecido: $NET_RANGE"
else
    MY_IP=$(ip route get 1.1.1.1 | awk '{print $7}' | head -1)
    NET_RANGE=$(echo $MY_IP | awk -F"." '{print $1"."$2"."$3".0/24"}')
    echo "[+] Rango de red detectado automáticamente: $NET_RANGE"
fi

# 🔥 Preguntar tipo de escaneo
echo ""
echo "Selecciona el tipo de escaneo:"
echo "1) ⚡ Fast Scan (top 1000 puertos)"
echo "2) 🕵 Full Scan (top 5000 puertos + OS)"
echo "3) 🐢 Stealth Scan (IDS friendly)"
echo "4) 🎯 Personalizado (puertos específicos)"
echo "5) 🚀 Top1000+SO (rápido con detección SO)"
echo "6) 💣 Mega Scan (top 10000 + todos scripts NSE)"
echo "7) 🕵 IDS Evasion (sigiloso, spoof MAC, fragmentación)"
echo "8) 📦 Vulners Scan (CVEs+CVSS via vulners.nse)"
read -p "👉 Opción [1-8]: " SCAN_TYPE

# 📦 Configurar opciones según el tipo
case "$SCAN_TYPE" in
    1)
        echo "[+] Iniciando Fast Scan..."
        PORTS="--top-ports 1000"
        EXTRA_OPTS="-sV"
        ;;
    2)
        echo "[+] Iniciando Full Scan..."
        PORTS="--top-ports 5000"
        EXTRA_OPTS="-A"
        ;;
    3)
        echo "[+] Iniciando Stealth Scan..."
        PORTS="--top-ports 1000"
        EXTRA_OPTS="-sV -T1 -f"
        ;;
    4)
        read -p "🔹 Introduce puertos (ej: 80,443 o 1-1024): " CUSTOM_PORTS
        PORTS="-p $CUSTOM_PORTS"
        read -p "🔹 ¿Incluir detección de SO? [S/n]: " DETECT_SO
        [[ "$DETECT_SO" =~ ^[Ss]$ || -z "$DETECT_SO" ]] && EXTRA_OPTS="-O" || EXTRA_OPTS=""
        ;;
    5)
        echo "[+] Iniciando Top1000+SO Scan..."
        PORTS="--top-ports 1000"
        EXTRA_OPTS="-O -sV"
        ;;
    6)
        echo "[+] Iniciando Mega Scan..."
        PORTS="--top-ports 10000"
        EXTRA_OPTS="-sV -O --script vuln,default,discovery,safe"
        ;;
    7)
        echo "[+] Iniciando IDS Evasion Scan..."
        PORTS="--top-ports 1000"
        EXTRA_OPTS="-sV -T1 -f --data-length 50 --spoof-mac 0"
        ;;
    8)
        echo "[+] Iniciando Vulners Scan..."
        PORTS="--top-ports 1000"
        if [ -f "/usr/share/nmap/scripts/vulners.nse" ]; then
            EXTRA_OPTS="-sV --script vulners"
            echo "[+] vulners.nse encontrado y activado"
        else
            EXTRA_OPTS="-sV"
            echo "[!] vulners.nse no encontrado, escaneo normal"
        fi
        ;;
    *)
        echo "❌ Opción no válida. Saliendo."
        exit 1
        ;;
esac

# 🛠️ Opciones avanzadas
NMAP_OPTS="$PORTS -T4 $EXTRA_OPTS --open --script-timeout 30s --max-parallelism 10"

# 🔥 Ejecutar Nmap
NMAP_OUTPUT="$RESULTS_DIR/nmap_scan.txt"
echo "[*] Ejecutando Nmap con opciones: $NMAP_OPTS"
sudo nmap $NMAP_OPTS "$NET_RANGE" -oN "$NMAP_OUTPUT"

# 📦 Crear CSV para otros scripts
CSV_OUTPUT="$RESULTS_DIR/servicios.csv"
grep -E "open" "$NMAP_OUTPUT" | awk -F'/' '{print $1}' | sort -u | while read -r PORT; do
    SERVICE=$(grep -A1 "$PORT/open" "$NMAP_OUTPUT" | grep "Service Info" | awk -F: '{print $2}' | xargs)
    VERSION=$(grep "$PORT/open" "$NMAP_OUTPUT" | awk '{print $5}')
    echo "$SERVICE,$VERSION" >> "$CSV_OUTPUT"
done
echo "[+] CSV creado: $CSV_OUTPUT"

# 📄 Crear informe resumen en TXT
INFORME_TXT="$RESULTS_DIR/INFORME_RESUMEN.txt"
{
    echo "==========================================="
    echo "        INFORME DE AUDITORIA DE RED"
    echo "         Autor: Jesus Rodriguez"
    echo "     Auditoria: $AUDIT_NAME"
    echo "        Fecha: $(date)"
    echo "==========================================="
    echo ""
    cat "$NMAP_OUTPUT"
} > "$INFORME_TXT"
echo "[+] Informe TXT creado: $INFORME_TXT"

# 🌐 Convertir TXT a HTML
INFORME_HTML="$RESULTS_DIR/INFORME_RESUMEN.html"
echo "<html><head><title>Informe Auditoria - $AUDIT_NAME</title></head><body><pre>" > "$INFORME_HTML"
cat "$INFORME_TXT" >> "$INFORME_HTML"
echo "</pre></body></html>" >> "$INFORME_HTML"
echo "[+] Informe HTML creado: $INFORME_HTML"

# 📄 Convertir TXT a PDF (si está disponible enscript+ps2pdf)
if command -v enscript >/dev/null && command -v ps2pdf >/dev/null; then
    enscript -B "$INFORME_TXT" -o - | ps2pdf - "$RESULTS_DIR/INFORME_${AUDIT_NAME}.pdf"
    echo "[+] Informe PDF creado"
else
    echo "[!] enscript o ps2pdf no disponibles, no se creó PDF"
fi

# 📦 Comprimir resultados
cd "$USER_HOME/Documents/Auditorias" && zip -r "$(basename $RESULTS_DIR).zip" "$(basename $RESULTS_DIR)"
echo "[+] Archivo ZIP creado: $(basename $RESULTS_DIR).zip"

# ✅ Finalización
echo "==========================================="
echo "✅ Auditoria completada"
echo "📁 Carpeta: $RESULTS_DIR"
echo "📄 TXT: $INFORME_TXT"
echo "🌐 HTML: $INFORME_HTML"
echo "📦 ZIP: $(basename $RESULTS_DIR).zip"
echo "==========================================="
