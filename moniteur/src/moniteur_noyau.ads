--  Squelette du moniteur (J3) : validation, puis refus par defaut.
--  La liste blanche, les roles, l'audit et la limite de debit restent a faire.
package Moniteur_Noyau
  with SPARK_Mode => On
is
   type Statut is (Refus_Entree_Invalide, Refus_Hors_Liste);

   procedure Traiter (Requete : in String; Resultat : out Statut)
   with
     Global => null,
     Pre    => Requete'First = 1;
end Moniteur_Noyau;
