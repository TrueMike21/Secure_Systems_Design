#!/usr/bin/env python3
"""R2 scenario 1 - Reniflage (sniffing) passif sur le banc isole SEED.

A lancer UNIQUEMENT sur le banc isole (10.9.0.0/24 et 192.168.60.0/24 via
seed-router), jamais sur un systeme tiers ou de l'Universite d'Ottawa.

Scenario observe (resultats scenarios.docx) :
  - seed-router (10.9.0.11) envoie un message UDP en clair vers hostA :
        echo "Hello from router!" | nc -u -w 1 10.9.0.5 9090
  - hostA-10.9.0.5 ecoute :
        nc -luv 9090
  - seed-attacker, sur le meme lien, capture tout le trafic bien qu'il ne
    lui soit pas destine : la charge "Hello from router!" est lisible en clair.

Ce script remplace le "tcpdump -i any -w volumes/capture1.pcap" de la capture
par un renifleur Scapy explicite qui, en plus d'ecrire le .pcap, imprime la
charge lisible de chaque paquet pour prouver la perte de confidentialite.

Propriete supposee : confidentialite sur le lien.
Evenement observe  : un tiers passif lit la charge UDP en clair.
Contre-mesure      : commutation + chiffrement en transit (TLS / IPsec).

Usage : r2_s1_reniflage.py [iface] [sortie.pcap] [nombre_paquets]
  defaut : eth0  /volumes/r2_s1_reniflage.pcap  97
"""
import sys

from scapy.all import Raw, sniff, wrpcap

iface = sys.argv[1] if len(sys.argv) > 1 else "eth0"
sortie = sys.argv[2] if len(sys.argv) > 2 else "/volumes/r2_s1_reniflage.pcap"
nombre = int(sys.argv[3]) if len(sys.argv) > 3 else 97


def montrer(p):
    """Affiche le resume et, si presente, la charge en clair du paquet."""
    if p.haslayer(Raw):
        charge = bytes(p[Raw].load)
        texte = charge.decode("utf-8", "replace").strip()
        print("{}  |  charge en clair : {}".format(p.summary(), texte))
    else:
        print(p.summary())


print("[reniflage] capture passive sur {} ({} paquets) -> {}".format(
    iface, nombre, sortie))
paquets = sniff(iface=iface, count=nombre, prn=montrer)
wrpcap(sortie, paquets)
print("[reniflage] {} paquets ecrits dans {}".format(len(paquets), sortie))
