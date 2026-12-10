# Politique de filtrage (R5)

## Portée et hypothèses
Trafic **traversant** le routeur (chaîne FORWARD) entre le réseau externe 10.9.0.0/24
et le réseau interne 192.168.60.0/24. Le trafic destiné au routeur lui-même n'est pas couvert.

**À vérifier sur le banc :** le choix de 10.9.0.0/24 comme côté externe, le serveur
192.168.60.5 et le service telnet (TCP/23).

## Propriétés
| Id | Propriété |
|----|-----------|
| P1 | Refus par défaut : un paquet qu'aucune propriété n'autorise est refusé. |
| P2 | L'adresse source doit appartenir au réseau de l'interface d'entrée, sinon refus. |
| P3 | Un paquet à l'état invalide est refusé. |
| P4 | Les paquets d'une connexion établie ou liée sont autorisés, sous réserve de P2. |
| P5 | Depuis l'externe, la seule nouvelle connexion permise est TCP/23 vers 192.168.60.5. |
| P6 | Depuis l'interne, les seules nouvelles communications permises sont TCP/23 et la requête d'écho ICMP. |
| P7 | Chaque refus est journalisé avec l'horodatage et la propriété en cause. |

Ordre d'évaluation : P2, P3, P4, P5, P6, puis P1.

## Organisations comparées
### Liste blanche ou liste noire
| Critère | Liste blanche (refus par défaut) | Liste noire (permis par défaut) |
|---|---|---|
| Service oublié | Bloqué : panne visible | Exposé : faille silencieuse |
| Nouvelle menace | Bloquée si non prévue comme service | Passe jusqu'à l'ajout d'une règle |
| Entretien | Déclarer chaque besoin | Suivre chaque menace |
| Preuve | Ensemble autorisé fini et énonçable | Ensemble autorisé non borné |

### Sans état ou à états
| Critère | À états | Sans état |
|---|---|---|
| Retour d'une session | Reconnu par le suivi de connexions | Règle large fondée sur ports et drapeaux |
| Paquet non sollicité | Refusé | Peut passer s'il imite un retour |
| Coût | Table de connexions, qui peut être saturée | Faible, sans mémoire |

## Choix
**Liste blanche à états.** Les exigences demandent le refus par défaut et le retour des
seules sessions ouvertes. Les services nécessaires sont peu nombreux et connus.
Contraintes acceptées : la table de connexions consomme des ressources et chaque nouveau
service exige une modification de la politique, de la fonction et des règles.

## Limites
La politique ne regarde pas le contenu des paquets. Telnet n'est pas chiffré. Le trafic
interne à un même réseau ne traverse pas le routeur. Un tunnel dans un service permis passe.
