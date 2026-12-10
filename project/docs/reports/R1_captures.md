# R1 : analyse des captures

Captures faites par l'équipe le 2026-12-01 (heure de la VM), archivées dans `network/pcaps/`.
Filtres : voir `network/filters/filtres_bpf.md`.

| Capture | Début | Durée | Paquets | Échanges |
|---|---|---|---|---|
| `r1_proto_icmp.pcap` | 12:41:35 | 3,07 s | 8 | 4 échos 10.9.0.5 vers 192.168.60.5 (id 31) |
| `r1_host_60_5.pcap` | 12:44:14 | 2,03 s | 6 | 3 échos 10.9.0.5 vers 192.168.60.5 (id 33) |
| `r1_subnet_60.pcap` | 12:45:34 | 12,93 s | 8 | 2 échos vers .5 (id 35), 2 vers .6 (id 36) |

## Couches et en-têtes

| Couche TCP/IP (OSI) | Champs observés | Interprétation |
|---|---|---|
| Accès réseau (2) | 02:42:0a:09:00:05 et 02:42:0a:09:00:0b, type 0x0800 | Les MAC de 10.9.0.5 et du routeur 10.9.0.11 : la trame ne porte pas la MAC du serveur |
| Internet (3), IPv4 | source, destination, TTL, DF, protocole 1 | Les adresses IP sont celles des extrémités |
| Internet (3), ICMP | type écho, `id`, `seq` | `id` et `seq` associent chaque réponse à sa requête |

ICMP n'a pas de ports : aucune couche transport n'apparaît dans ces captures.

## Comportement observé

- **Point de capture.** Les requêtes ont un TTL de 64 et les réponses de 63. Les réponses ont
  donc déjà traversé le routeur, les requêtes pas encore : la capture est faite côté 10.9.0.0/24.
- **Routage.** Les adresses MAC restent les mêmes quand la destination passe de .5 à .6 : pour
  l'hôte A, les deux machines sont derrière le même routeur.
- **Aucune perte.** Chaque requête a sa réponse, de 31 à 44 microsecondes plus tard.
- **Filtres.** `host 192.168.60.5` n'aurait pas retenu les échos vers .6, que le filtre de
  sous-réseau retient.

## Lien avec la politique

Ces pings externes vers l'interne réussissent parce qu'aucun filtrage n'était actif. La
politique les refuse (P1, cas D05 et K05) : ces captures servent d'état « avant ».

## Limite

Les trois captures ne contiennent que de l'ICMP. Une session telnet légitime serait utile :
elle montrerait la couche transport et servirait de trafic légitime pour R4.
