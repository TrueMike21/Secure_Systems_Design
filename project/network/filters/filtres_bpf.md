# R1 : filtres BPF

Les fichiers `.pcap` ne conservent pas le filtre utilisé. Les filtres ci-dessous sont
**déduits des noms de fichiers et du contenu** : à confirmer par l'équipe.

| Capture | Type | Filtre BPF | Paquets |
|---|---|---|---|
| `r1_proto_icmp.pcap` | protocole | `icmp` | 8 |
| `r1_host_60_5.pcap` | hôte | `host 192.168.60.5` | 6 |
| `r1_subnet_60.pcap` | sous-réseau | `net 192.168.60.0/24` | 8 |

Dans `seed-router`, sur l'interface du réseau 10.9.0.0/24 :

    tcpdump -n -i eth0 -w /volumes/r1_proto_icmp.pcap icmp
    tcpdump -n -i eth0 -w /volumes/r1_host_60_5.pcap host 192.168.60.5
    tcpdump -n -i eth0 -w /volumes/r1_subnet_60.pcap net 192.168.60.0/24

Relecture : `tcpdump -nn -e -v -r fichier.pcap`
