# Matrice exigences, preuves et essais

| Exigence | Contrat ou artefact | Essais | Preuve ou résultat | État |
|---|---|---|---|---|
| R1 | `network/pcaps/r1_*.pcap` | relecture tcpdump | `docs/reports/R1_captures.md` | Captures d'écran à ajouter |
| R2 | | | | Équipe |
| R3 | | | | Équipe |
| R4 | `network/snort/local.rules` | captures R1, fichier synthétique | 0 alerte sur R1, alertes sur la rafale | À rejouer sur R2 |
| R5 | `network/firewall/politique.md` | | | Hypothèses à vérifier sur le banc |
| R6 | `network/firewall/regles.v4` | chargement sans réseau | syntaxe valide | À charger sur le banc |
| R7 | `Politique.Decider` | D01 à D12, X2 | `rapport_preuve.txt` | Fait |
| R8 | `network/scripts/r8_conformite.py` | K01 à K10 | | À exécuter |
| M1 | `Validator.Validate_Input` | V01 à V04, X1 | `rapport_preuve.txt` | Fait |
| M2 | `Commandes`, `Traiter` | C01 à C09, A01 à A04, N01, X5 | `rapport_preuve.txt` | Fait |
| M3 | `Audit.Ajouter`, `Coherent` | Q01 à Q04, X3 | `rapport_preuve.txt` | Fait |
| M4 | `Debit.Demander` | T01 à T06, X4, X6 | `rapport_preuve.txt` | Fait |
| M5 | tous les paquets SPARK | X1 à X6 | `gnatprove.out` : 165/165 | Fait |
| M6 | `Moniteur_Noyau`, `moniteur.c` | I01, I02, P01, P02 | `essais_*_linux.txt` | Fait |
| M7 | `tests/` | 45 entrées, saturation, comparaison | `essais_*.txt` | Fait |
| M8 | `gpr/moniteur.gpr`, `Makefile` | harnais | `gnatprove_windows.out` : 202/202, `essais_*_windows.txt` | Fait, sauf `moniteur_cli.exe`, bloqué par Windows |
| M9 | `docs/` | | | Parties personnelles : équipe |

X1 à X6 désignent ici les mutations de `tests/mutations.sh`, pas les entrées X01 à X45 du corpus.
