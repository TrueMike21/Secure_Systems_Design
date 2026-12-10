--  File d'audit circulaire de 256 entrees (M3).
--  File pleine : l'entree la plus ancienne est ecrasee, la perte est comptee
--  et les numeros de sequence la rendent visible.
with Types_Communs; use Types_Communs;
with Commandes;
with Politique;

package Audit
  with SPARK_Mode => On
is
   pragma Unevaluated_Use_Of_Old (Allow);

   Capacite : constant := 256;
   subtype Nombre is Natural range 0 .. Capacite;
   subtype Rang   is Positive range 1 .. Capacite;

   type Motif is (Autorisee,
                  Refus_Horloge,
                  Refus_Debit,
                  Refus_Entree_Invalide,
                  Refus_Reseau,
                  Refus_Commande,
                  Refus_Option,
                  Refus_Role);

   type Entree is record
      Numero   : Compteur             := 0;
      Moment   : Instant              := 0;
      Client   : Id_Client            := 1;
      Qui      : Commandes.Role       := Commandes.Lecteur;
      Commande : Commandes.Commande   := Commandes.Inconnue;
      Regle    : Politique.Regle      := Politique.P1_Defaut;
      Resultat : Motif                := Refus_Commande;
   end record;

   function Numerotee (E : Entree; N : Compteur) return Entree is
     ((Numero   => N,        Moment => E.Moment, Client   => E.Client,
       Qui      => E.Qui,    Commande => E.Commande, Regle => E.Regle,
       Resultat => E.Resultat));

   type Journal is private;

   function Taille    (J : Journal) return Nombre;
   function Total     (J : Journal) return Compteur;
   function Perdues   (J : Journal) return Compteur;
   function Extraites (J : Journal) return Compteur;

   --  Rang 1 : la plus ancienne ; rang Taille (J) : la plus recente
   function Element (J : Journal; R : Rang) return Entree
   with Pre => R <= Taille (J);

   --  Aucune perte silencieuse : toute entree ecrite est presente,
   --  extraite ou comptee comme perdue (tant que Total n'est pas sature)
   function Coherent (J : Journal) return Boolean is
     (if Total (J) < Compteur'Last then
         Perdues (J) <= Total (J)
         and then Extraites (J) <= Total (J) - Perdues (J)
         and then Compteur (Taille (J)) =
                    Total (J) - Perdues (J) - Extraites (J));

   procedure Vider (J : out Journal)
   with
     Global => null,
     Post   => Taille (J) = 0 and Total (J) = 0 and Perdues (J) = 0
               and Extraites (J) = 0 and Coherent (J);

   --  Le numero de E est remplace par le numero de sequence
   procedure Ajouter (J : in out Journal; E : in Entree)
   with
     Global => null,
     Pre    => Coherent (J),
     Post   =>
       Coherent (J)
       and then Total (J) = Suivant (Total (J)'Old)
       and then Extraites (J) = Extraites (J)'Old
       and then Taille (J) >= 1
       and then Element (J, Taille (J)) = Numerotee (E, Total (J))
       and then
         (if Taille (J)'Old < Capacite then
             Taille (J) = Taille (J)'Old + 1
             and then Perdues (J) = Perdues (J)'Old
             and then (for all R in 1 .. Taille (J)'Old =>
                         Element (J, R) = Element (J'Old, R))
          else
             Taille (J) = Capacite
             and then Perdues (J) = Suivant (Perdues (J)'Old)
             and then (for all R in 1 .. Capacite - 1 =>
                         Element (J, R) = Element (J'Old, R + 1)));

   procedure Extraire (J : in out Journal; E : out Entree)
   with
     Global => null,
     Pre    => Coherent (J) and then Taille (J) > 0,
     Post   =>
       Coherent (J)
       and then E = Element (J'Old, 1)
       and then Taille (J) = Taille (J)'Old - 1
       and then Total (J) = Total (J)'Old
       and then Perdues (J) = Perdues (J)'Old
       and then Extraites (J) = Suivant (Extraites (J)'Old)
       and then (for all R in 1 .. Taille (J) =>
                   Element (J, R) = Element (J'Old, R + 1));

private
   type Table is array (Rang) of Entree;

   type Journal is record
      Donnees      : Table    := (others => <>);
      Tete         : Rang     := 1;
      Occupe       : Nombre   := 0;
      Nb_Total     : Compteur := 0;
      Nb_Perdues   : Compteur := 0;
      Nb_Extraites : Compteur := 0;
   end record;

   --  Case du R-ieme element en partant de la tete
   function Place (Tete : Rang; R : Rang) return Rang is
     (if R - 1 <= Capacite - Tete then Tete + (R - 1)
      else R - 1 - (Capacite - Tete));

   function Taille    (J : Journal) return Nombre   is (J.Occupe);
   function Total     (J : Journal) return Compteur is (J.Nb_Total);
   function Perdues   (J : Journal) return Compteur is (J.Nb_Perdues);
   function Extraites (J : Journal) return Compteur is (J.Nb_Extraites);

   function Element (J : Journal; R : Rang) return Entree is
     (J.Donnees (Place (J.Tete, R)));
end Audit;
