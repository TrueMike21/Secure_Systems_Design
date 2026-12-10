# R4 : règle Snort (ébauche)

Relire une capture sans émettre de trafic :

    cd network/snort
    snort -q -A console -k none -c snort_essai.conf -r ../pcaps/r1_proto_icmp.pcap

**Type.** Signature (SYN seul, vers 192.168.60.5:23) complétée par un seuil de fréquence.
Ce n'est pas une détection par anomalie : aucun profil normal n'est appris.

**Faux positifs.** Plus de 20 ouvertures légitimes par seconde vers le serveur (reprise
simultanée de nombreux clients, test de charge).

**Faux négatifs.** Inondation de 20 SYN par seconde ou moins ; autre port ou autre hôte ;
attaque sans SYN (RST, injection de session).

**État.** Vérifiée hors ligne seulement : aucune alerte sur les trois captures R1, alerte sur
un fichier **synthétique** (`scripts/synthese_syn.py`). Ce fichier n'est pas une preuve : il
faut rejouer la règle sur la capture malveillante de R2 et sur une session telnet légitime.
Si le scénario retenu en R3 n'est pas la rafale de SYN, la règle doit être adaptée.
