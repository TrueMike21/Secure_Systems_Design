#!/bin/bash
# R6 : (re)charge les regles dans seed-router. A lancer DANS le conteneur :
#   /volumes/firewall/charger.sh            charge
#   /volumes/firewall/charger.sh --essai    verifie la syntaxe sans charger
set -euo pipefail
ICI=$(cd "$(dirname "$0")" && pwd)

# Garde-fou : refuse de tourner ailleurs que sur le routeur du banc
interface () { ip -o -4 addr show | awk -v a="$1" '$4 == a { sub(/@.*/, "", $2); print $2 }'; }
EXT=$(interface 10.9.0.11/24)
INT=$(interface 192.168.60.11/24)
if [ -z "$EXT" ] || [ -z "$INT" ]; then
   echo "Ce n'est pas seed-router (10.9.0.11 et 192.168.60.11 absents) : rien n'est charge." >&2
   exit 1
fi

REGLES=$(sed "s/@EXT@/$EXT/; s/@INT@/$INT/" "$ICI/regles.v4")
iptables-restore --test <<< "$REGLES"
[ "${1:-}" = "--essai" ] && { echo "Syntaxe valide (externe=$EXT interne=$INT)"; exit 0; }
iptables-restore <<< "$REGLES"
echo "Regles chargees (externe=$EXT interne=$INT)"
iptables -nvL FORWARD --line-numbers
