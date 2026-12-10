#!/usr/bin/env python3
"""R8 : compare la politique et le pare-feu charge dans seed-router.

A lancer sur la VM SEED, banc demarre et regles chargees (firewall/charger.sh).
N'envoie que des connexions et des pings ordinaires entre les conteneurs du banc.
La regle appliquee est lue dans les compteurs iptables (commentaires P1 a P6).
"""
import re
import subprocess
import sys

A, H1, H2, H3 = "hostA-10.9.0.5", "host1-192.168.60.5", "host2-192.168.60.6", "host3-192.168.60.7"
TCP, UDP, PING = "nc -nz -w 1 {} {}", "echo x | nc -nu -w 1 {} {}", "ping -n -c 1 -W 1 {}"

# nom, emetteur, commande, propriete attendue (network/firewall/politique.md)
CAS = [
    ("K01 telnet externe vers .5",  A,  TCP.format("192.168.60.5", 23), "P5"),
    ("K02 telnet externe vers .6",  A,  TCP.format("192.168.60.6", 23), "P1"),
    ("K03 TCP/80 externe vers .5",  A,  TCP.format("192.168.60.5", 80), "P1"),
    ("K04 UDP/23 externe vers .5",  A,  UDP.format("192.168.60.5", 23), "P1"),
    ("K05 ping externe vers .5",    A,  PING.format("192.168.60.5"),    "P1"),
    ("K06 TCP/22 externe vers .7",  A,  TCP.format("192.168.60.7", 22), "P1"),
    ("K07 ping interne vers A",     H1, PING.format("10.9.0.5"),        "P6"),
    ("K08 telnet interne vers A",   H2, TCP.format("10.9.0.5", 23),     "P6"),
    ("K09 TCP/80 interne vers A",   H2, TCP.format("10.9.0.5", 80),     "P1"),
    ("K10 UDP/53 interne vers A",   H3, UDP.format("10.9.0.5", 53),     "P1"),
]
AUTORISE = {"P4", "P5", "P6"}


def docker(conteneur, commande):
    return subprocess.run(["docker", "exec", conteneur, "bash", "-c", commande],
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=20)


def compter(texte):
    """Somme les paquets par propriete dans la chaine FORWARD de iptables-save -c."""
    total = {}
    for n, p in re.findall(r'^\[(\d+):\d+\] -A FORWARD .*--comment "?(P\d)"?', texte, re.M):
        total[p] = total.get(p, 0) + int(n)
    return total


def compteurs():
    r = docker("seed-router", "iptables-save -c -t filter")
    c = compter(r.stdout)
    if r.returncode or "P1" not in c:
        sys.exit("Regles absentes de seed-router : lancer firewall/charger.sh d'abord.\n" + r.stdout)
    return c


def main():
    ecarts = 0
    print("cas | attendu | observe | retour P4 | conforme")
    for nom, source, commande, attendu in CAS:
        avant = compteurs()
        docker(source, commande)
        apres = compteurs()
        vus = {p for p in apres if apres[p] > avant.get(p, 0)}
        observe = "+".join(sorted(vus - {"P4"})) or "aucune"
        # Un paquet autorise doit aussi voir passer son retour (P4)
        ok = observe == attendu and ("P4" in vus) == (attendu in AUTORISE)
        ecarts += not ok
        print(f"{nom} | {attendu} | {observe} | {'oui' if 'P4' in vus else 'non'} | {'OUI' if ok else 'NON'}")
    print(f"Cas : {len(CAS)}  Ecarts : {ecarts}")
    return ecarts > 0


if __name__ == "__main__":
    sys.exit(main())
