#!/usr/bin/env python3
"""Ecrit un fichier pcap synthetique (aucun paquet n'est emis) pour essayer la regle R4.

Usage : synthese_syn.py SORTIE.pcap NOMBRE DUREE_SECONDES
"""
import sys
from scapy.all import IP, TCP, Ether, wrpcap

sortie, nombre, duree = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])
paquets = []
for i in range(nombre):
    p = (Ether(src="02:42:0a:09:00:05", dst="02:42:0a:09:00:0b")
         / IP(src="10.9.0.5", dst="192.168.60.5") / TCP(sport=40000 + i, dport=23, flags="S", seq=i))
    p.time = 1_700_000_000 + i * duree / nombre
    paquets.append(p)
wrpcap(sortie, paquets)
