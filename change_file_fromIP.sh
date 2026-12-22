#!/bin/bash

set -euo pipefail

# --------------------------------
# Configuration
# --------------------------------

IP_FILE="/home/vboxuser/share/vbox-host-ip.txt"
PROXY_PORT="3128"

if [[ ! -f "$IP_FILE" ]]; then
    echo "Fichier des IP introuvable : $IP_FILE"
    exit 1
fi

mapfile -t IPS < <(tr -d '\r' < "$IP_FILE")

if [[ ${#IPS[@]} -ne 2 ]]; then
    echo "ERREUR : 2 adresses IP sont attendues."
    exit 1
fi

WIP1="${IPS[0]}"
WIP2="${IPS[1]}"

FILES=(
    "/etc/apt/apt.conf.d/proxy.conf"
    "/etc/environment"
    "/usr/lib/systemd/system/docker.service"
    "/etc/systemd/system/docker.service.d/http-proxy.conf"
)

# -----------------------------------------
# Vérification des droits
# -----------------------------------------

#if [[ $EUID -ne 0 ]]; then
#    echo "Lancer le script avec sudo."
#    exit 1
#fi

# -----------------------------------------
# Test des deux adresses IP
# -----------------------------------------

echo "Test de connexion vers l'hôte Windows..."

IP1_OK=0
IP2_OK=0

ping -c 2 -W 2 "$WIP1" >/dev/null 2>&1 && IP1_OK=1 || true
ping -c 2 -W 2 "$WIP2" >/dev/null 2>&1 && IP2_OK=1 || true

echo $WIP1
echo $WIP2


if [[ $IP1_OK -eq 1 && $IP2_OK -eq 0 ]]; then
    WINDOWS_IP="$WIP1"
elif [[ $IP1_OK -eq 0 && $IP2_OK -eq 1 ]]; then
    WINDOWS_IP="$WIP2"
else
    echo "ERREUR : impossible de déterminer l'adresse Windows."
    echo "  $WIP1 : $IP1_OK"
    echo "  $WIP2 : $IP2_OK"
    echo "Aucune modification effectuée."
    exit 1
fi

echo "IP Windows détectée : $WINDOWS_IP"

# -----------------------------------------
# Modification des variables d'environnement
# -----------------------------------------
#echo
#echo "Modification des variable d'environnement http_proxy, http_proxys, HTTP_PROXY et HTTPS_PROXY"

#source ./change_V_env.sh $WINDOWS_IP $PROXY_PORT

# -----------------------------------------
# Vérification des fichiers
# -----------------------------------------

for FILE in "${FILES[@]}"; do
    if [[ ! -f "$FILE" ]]; then
        echo "ERREUR : fichier introuvable : $FILE"
        exit 1
    fi
done

# -----------------------------------------
# Remplacement des IP
# -----------------------------------------
echo
echo "Mise à jour des fichiers de configuration..."

# Échappement des points pour les expressions régulières
IP1_REGEX="${WIP1//./\\.}"
IP2_REGEX="${WIP2//./\\.}"

for FILE in "${FILES[@]}"; do

    TEMP_FILE=$(mktemp)

    sed -e "s/$WIP1/$WINDOWS_IP/g" -e "s/$WIP2/$WINDOWS_IP/g" "$FILE" > "$TEMP_FILE"

    if ! cmp -s "$FILE" "$TEMP_FILE"; then

        cp -p "$FILE" "$FILE.bak"
        cat "$TEMP_FILE" > "$FILE"

        echo "[OK] $FILE modifié"

    else
        echo "[INFO] $FILE déjà à jour"
    fi

    rm -f "$TEMP_FILE"

done

# -----------------------------------------
# Configuration proxy Firefox
# -----------------------------------------

FIREFOX_DIR="/etc/firefox/policies"
FIREFOX_FILE="$FIREFOX_DIR/policies.json"

mkdir -p "$FIREFOX_DIR"

cat > "$FIREFOX_FILE" <<EOF
{
  "policies": {
    "Proxy": {
      "Mode": "manual",
      "HTTPProxy": "$WINDOWS_IP:$PROXY_PORT",
      "SSLProxy": "$WINDOWS_IP:$PROXY_PORT",
      "UseHTTPProxyForAllProtocols": true
    }
  }
}
EOF

# -----------------------------------------
# Rechargement systemd et docker
# -----------------------------------------
echo
echo "Relance des services..."
systemctl daemon-reload
systemctl restart docker

echo
echo "======================================"
echo "Configuration terminée"
echo "IP Windows : $WINDOWS_IP"
echo "Port : $PROXY_PORT"
echo "Sauvegardes : fichiers .bak"
echo "======================================"
echo " NOTA : Commande à exécuter pour modifier les ENV PROXY "
echo " source ./change_V_env.sh $WINDOWS_IP $PROXY_PORT"
echo "======================================"

