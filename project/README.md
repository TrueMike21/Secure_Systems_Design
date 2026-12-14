# Du paquet capturé au moniteur prouvé

**CEG 4799 / CSI 4539 — Projet final (laboratoires 4 et 5)**

Énoncé : `project_instructions.md`.

## État d'avancement

| Partie | État |
|---|---|
| R1 | **Fait** — Trois captures réalisées (`R1_ICMP.pcap`, `R1_HOST.pcap`, `R1_SUBNET.pcap`), analysées dans Wireshark et documentées avec leurs tableaux d'observation. |
| R2 | **À faire** — Scénarios du laboratoire 4 à observer sur le banc isolé. |
| R3 | **À faire** — Analyse des captures et identification des comportements anormaux à partir des scénarios R2. |
| R4 | **Fait** — Règle Snort préparée et vérifiée hors ligne. Validation sur le banc à compléter. |
| R5 | **Fait** — Politique de pare-feu P1 à P7 documentée dans `network/firewall/politique.md`. |
| R6 | **Fait** — Script `scripts/parefeu.sh` préparé, règles chargées et testées sur le banc SEED. Vérification des autorisations, des refus et des compteurs iptables. |
| R7 | **Fait** — Fonction de décision implémentée et vérifiée avec les essais du harnais Ada (17/17 réussis). Preuves SPARK disponibles. |
| R8 | **Fait** — Tests de conformité T01 à T13 exécutés sur le banc SEED, avec vérification des comportements autorisés et interdits, ainsi qu'un test de correction d'une règle trop permissive. |
| M1 à M7 | **Faits** — Implémentation, essais, vérifications et preuves documentés pour les différentes fonctionnalités du moniteur. |
| M8 | **Fait** — Compilation, essais et vérifications sous Linux et Windows. Limite documentée : `moniteur_cli.exe` peut être bloqué par Smart App Control sous Windows. |
| M9 | **Fait** — Fiches d'exigences, matrice de traçabilité et rapport final complétés, relus et validés. |

## Moniteur (Linux)

Outils utilisés : GNAT 9.4.0, GPRbuild Community 2019, GNATprove 12.1.0 (dans `~/gnatprove`), Python 3 et gcc.

Depuis `monitor/` :

```bash
export PATH=$HOME/gnatprove/bin:$PATH

gprbuild -P gpr/moniteur.gpr
./obj/harnais

gnatprove -P gpr/moniteur.gpr --mode=flow --report=all
gnatprove -P gpr/moniteur.gpr --mode=all --level=2 -j1 --report=all

bash tests/mutations.sh

make -C c_reference
./c_reference/harnais_c

python3 tests/harnais.py obj/moniteur_cli c_reference/moniteur_c_cli
```

Les journaux et résultats de preuve sont conservés dans `monitor/proof/`.

## Moniteur (Windows — PowerShell)

Outils utilisés : GNAT 16.1.0, GPRbuild 26.0.1 et GNATprove 16.1.0, installés par Alire.

Depuis `monitor` :

```powershell
$c = "$env:LOCALAPPDATA\alire\cache"
$d = Get-Item "$c\toolchains\gnat_native_*\bin", "$c\toolchains\gprbuild_*\bin", "$c\releases\gnatprove_*\bin"
$env:PATH = ($d.FullName -join ";") + ";" + $env:PATH

gprbuild -P gpr\moniteur.gpr
.\obj\harnais.exe

gnatprove -P gpr\moniteur.gpr --mode=all --level=2 -j1 --report=all
```

**Limite connue :** le Contrôle intelligent des applications de Windows peut bloquer l'exécution d'un programme récemment compilé, notamment `moniteur_cli.exe`.

## Version C sous Windows (MinGW-w64)

Depuis `monitor\c_reference` :

```powershell
gcc -std=c11 -Wall -Wextra -O2 -o moniteur_c_cli.exe moniteur_c_cli.c moniteur.c

gcc -std=c11 -Wall -Wextra -O2 -I. -o harnais_c.exe ..\tests\harnais_c.c moniteur.c

.\harnais_c.exe
python ..\tests\harnais.py .\moniteur_c_cli.exe
```

## Pare-feu (banc SEED isolé)

Les règles du pare-feu sont définies dans `network/firewall/`.

Le script `scripts/parefeu.sh` met en œuvre la politique de filtrage et les règles P1 à P7.

Les essais R6 et R8 ont notamment permis de vérifier :
- Le trafic autorisé entre les réseaux internes.
- Le blocage des connexions non autorisées.
- Les règles d'accès TCP/23 et les restrictions associées.
- La journalisation des paquets refusés.
- Les compteurs des règles de filtrage.
- La correction d'une règle ICMP trop permissive.

Les résultats des essais R8 sont documentés dans le rapport final.

## Documentation et preuves

- `network/` : captures réseau, filtres BPF, règle Snort, politique et scripts de pare-feu.
- `monitor/src/` : implémentation Ada/SPARK.
- `monitor/tests/` : harnais et corpus de tests.
- `monitor/c_reference/` : version C du moniteur.
- `monitor/proof/` : rapports et journaux de compilation, essais et preuves.
- `docs/` : analyses, fiches d'exigences et matrice de traçabilité.

Le rapport final présente les résultats, les preuves disponibles, les limites rencontrées et les contributions des membres de l'équipe.

## Répartition des contributions

- **Binta Cherif Bah :** exigences R1 à R8 — captures et analyse réseau, politique et configuration du pare-feu, essais de sécurité et documentation.
- **Michel Ulrich Kouomou Tchuentheu :** exigences M1 à M8 — développement du moniteur Ada et C, harnais, tests et vérification SPARK.

La documentation et le rapport final (M9) ont été réalisés et validés en équipe.
