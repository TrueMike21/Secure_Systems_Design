#!/bin/bash
# Mutations : chaque erreur volontaire doit faire echouer la preuve.
# Usage (Linux, gnatprove dans le PATH) : tests/mutations.sh
cd "$(dirname "$0")/.." || exit 1
MANQUES=0

muter () {  # nom, fichier, expression sed, unite a prouver
   local d; d=$(mktemp -d)
   cp -r gpr src tests "$d"
   sed -i "$3" "$d/src/$2"
   echo "=== $1 ($2)"
   if cmp -s "src/$2" "$d/src/$2"; then
      echo "MUTATION NON APPLIQUEE"; MANQUES=$((MANQUES + 1)); rm -rf "$d"; return
   fi
   diff "src/$2" "$d/src/$2"
   (cd "$d" && gnatprove -P gpr/moniteur.gpr -u "$4" --level=2 -j1 \
      --report=fail --output=oneline 2>&1) > "$d/sortie"
   if grep -E '(high|medium|low):' "$d/sortie"; then echo "DETECTEE"
   else echo "NON DETECTEE"; tail -5 "$d/sortie"; MANQUES=$((MANQUES + 1)); fi
   rm -rf "$d"
}

muter "X1 le validateur refuse tout" validator.adb \
   's/Is_Valid := True;/Is_Valid := False; Out_Len := 0; Sanitized := (others => ASCII.NUL);/' validator.adb
muter "X2 autorisation par defaut" politique.adb \
   '/else$/,/end if/s/(False, P1_Defaut)/(True, P6_Sortant)/' politique.adb
muter "X3 perte non comptee" audit.adb \
   '/J.Nb_Perdues  *:=/d' audit.adb
muter "X4 neuf requetes par seconde" debit.ads \
   's/elsif Echeance (L, C, 0) > T then/elsif Echeance (L, C, 1) > T then/' debit.adb
muter "X5 role non verifie" moniteur_noyau.adb \
   's/elsif not Droits (Qui, C) then/elsif False then/' moniteur_noyau.adb

muter "X6 place liberee 1 ms trop tot" debit.ads \
   's/elsif Echeance (L, C, 0) > T then/elsif Echeance (L, C, 0) > T + 1 then/' debit.adb

echo "Mutations non detectees : $MANQUES"
exit "$MANQUES"
