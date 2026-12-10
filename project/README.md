# Du paquet capturé au moniteur prouvé

CEG 4799 / CSI 4539, projet final (laboratoires 4 et 5). Énoncé : `project_instructions.md`.

## État

| Partie | État |
|---|---|
| R1 | Captures faites par l'équipe, analyse dans `docs/reports/R1_captures.md`. Captures d'écran annotées à ajouter |
| R2, R3 | **À faire par l'équipe** sur le banc isolé |
| R4 | Règle Snort ébauchée, vérifiée hors ligne seulement |
| R5 | Politique écrite : `network/firewall/politique.md` |
| R6 | Règles écrites, chargées seulement dans un conteneur jetable sans réseau |
| R7 | Prouvée |
| R8 | Script prêt, **jamais exécuté sur le banc** |
| M1 à M7 | Faits, prouvés ou essayés sous Linux |
| M8 | Compilé, prouvé et essayé sous Linux et Windows ; `moniteur_cli.exe` bloqué par Windows |
| M9 | Fiches et matrice faites ; journal, rapport final et rapports individuels à faire par l'équipe |

## Moniteur (Linux)

Outils utilisés : GNAT 9.4.0, GPRbuild Community 2019, GNATprove 12.1.0 (dans `~/gnatprove`),
Python 3, gcc. Depuis `monitor/` :

    export PATH=$HOME/gnatprove/bin:$PATH
    gprbuild -P gpr/moniteur.gpr
    ./obj/harnais
    gnatprove -P gpr/moniteur.gpr --mode=flow --report=all
    gnatprove -P gpr/moniteur.gpr --mode=all --level=2 -j1 --report=all
    bash tests/mutations.sh

    make -C c_reference
    ./c_reference/harnais_c
    python3 tests/harnais.py obj/moniteur_cli c_reference/moniteur_c_cli

Résultats enregistrés : `monitor/proof/`.

## Moniteur (Windows, PowerShell)

GNAT 16.1.0, GPRbuild 26.0.1 et GNATprove 16.1.0, installés par Alire. Depuis `monitor` :

    $c = "$env:LOCALAPPDATA\alire\cache"
    $d = Get-Item "$c\toolchains\gnat_native_*\bin", "$c\toolchains\gprbuild_*\bin", "$c\releases\gnatprove_*\bin"
    $env:PATH = ($d.FullName -join ";") + ";" + $env:PATH
    gprbuild -P gpr\moniteur.gpr
    .\obj\harnais.exe
    gnatprove -P gpr\moniteur.gpr --mode=all --level=2 -j1 --report=all

Le Contrôle intelligent des applications peut bloquer un programme qui vient d'être compilé.

## Version C sous Windows (MinGW-w64)

Depuis `monitor\c_reference` :

    gcc -std=c11 -Wall -Wextra -O2 -o moniteur_c_cli.exe moniteur_c_cli.c moniteur.c
    gcc -std=c11 -Wall -Wextra -O2 -I. -o harnais_c.exe ..\tests\harnais_c.c moniteur.c
    .\harnais_c.exe
    python ..\tests\harnais.py .\moniteur_c_cli.exe

## Pare-feu (banc isolé seulement)

Sur la VM, depuis `~/Lab4-5`, banc démarré :

    cp -r project/network/firewall volumes/
    docker exec seed-router bash /volumes/firewall/charger.sh --essai
    docker exec seed-router bash /volumes/firewall/charger.sh
    python3 project/network/scripts/r8_conformite.py
    docker exec seed-router bash /volumes/firewall/decharger.sh

Journal des refus (P7), dans un autre terminal, pendant les essais :

    docker exec -it seed-router tcpdump -n -i nflog:5 -w /volumes/r6_refus.pcap

## Organisation

- `network/` : captures, filtres BPF, règle Snort, pare-feu, scripts
- `monitor/src` : SPARK ; `tests` : harnais et corpus ; `c_reference` : version C ; `proof` : rapports
- `docs/` : analyses, fiches d'exigence, matrice
