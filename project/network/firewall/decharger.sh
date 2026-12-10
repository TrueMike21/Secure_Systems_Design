#!/bin/bash
# Retire le filtrage de seed-router. A lancer DANS le conteneur.
set -eu
ip -o -4 addr show | grep -q ' 10\.9\.0\.11/24 ' || { echo "Ce n'est pas seed-router." >&2; exit 1; }
iptables -P FORWARD ACCEPT
iptables -F FORWARD
for c in REFUS_P1 REFUS_P2 REFUS_P3; do iptables -F $c; iptables -X $c; done
