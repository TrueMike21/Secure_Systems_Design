# Moniteur

    gprbuild -P moniteur.gpr
    ./obj/harnais
    gnatprove -P moniteur.gpr --mode=flow --report=all
    gnatprove -P moniteur.gpr --mode=prove --level=2 --report=all

Changements par rapport au validateur du laboratoire 3 :
- `Max_Length` : 64 -> 256 (exigence M1) ;
- espace ajoute au jeu admissible (commandes avec options, M2). A confirmer avec l'assistant.

Fait : validateur, fonction de decision (R7), squelette (J3).
A faire : M2 a M8.
